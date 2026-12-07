program caida_paracaidista
  use, intrinsic :: ieee_arithmetic, only: ieee_is_finite
  implicit none

  real(kind=8), parameter :: gravedad = 9.81_8
  real(kind=8), parameter :: paso = 0.01_8
  real(kind=8), parameter :: velocidad_objetivo = 8.0_8 * 1000.0_8 / 3600.0_8
  real(kind=8), parameter :: tolerancia = 0.0001_8

  call ejecutar()

contains

  subroutine ejecutar()
    real(kind=8) :: masa_paracaidista, masa_equipamiento, altura_salto
    real(kind=8) :: peso_total, beta, velocidad_impacto
    logical :: ok

    call leer_datos(masa_paracaidista, masa_equipamiento, altura_salto, ok)
    if (.not. ok) stop 1
    if (.not. datos_validos(masa_paracaidista, masa_equipamiento, altura_salto)) then
      write(*, '(A)') 'Las masas y la altura deben ser positivas (el equipamiento puede ser cero).'
      stop 1
    end if

    peso_total = (masa_paracaidista + masa_equipamiento) * gravedad
    if (.not. ieee_is_finite(peso_total)) then
      write(*, '(A)') 'El peso total excede el rango numerico permitido.'
      stop 1
    end if

    call encontrar_beta(peso_total, altura_salto, velocidad_objetivo, &
                        tolerancia, gravedad, paso, beta, velocidad_impacto, ok)
    if (.not. ok) then
      write(*, '(A)') 'No se pudo encontrar beta: revise los datos o los limites de simulacion.'
      stop 1
    end if
    call mostrar_resultados(peso_total, beta, velocidad_impacto, &
                            velocidad_objetivo, tolerancia)
  end subroutine ejecutar

  subroutine leer_valor(mensaje, error, valor, ok)
    character(len=*), intent(in) :: mensaje, error
    real(kind=8), intent(out) :: valor
    logical, intent(out) :: ok
    integer :: ios

    write(*, '(A)', advance='no') mensaje
    read(*, *, iostat=ios) valor
    ok = ios == 0
    if (.not. ok) write(*, '(A)') error
  end subroutine leer_valor

  subroutine leer_datos(masa, equipamiento, altura, ok)
    real(kind=8), intent(out) :: masa, equipamiento, altura
    logical, intent(out) :: ok

    call leer_valor('Masa del paracaidista (kg): ', &
                    'Entrada no valida para la masa del paracaidista.', masa, ok)
    if (.not. ok) return
    call leer_valor('Masa de la impedimenta/equipamiento (kg): ', &
                    'Entrada no valida para la masa del equipamiento.', equipamiento, ok)
    if (.not. ok) return
    call leer_valor('Altura de salto (m): ', &
                    'Entrada no valida para la altura.', altura, ok)
  end subroutine leer_datos

  function datos_validos(masa, equipamiento, altura) result(ok)
    real(kind=8), intent(in) :: masa, equipamiento, altura
    logical :: ok

    ok = ieee_is_finite(masa) .and. masa > 0.0_8 .and. &
         ieee_is_finite(equipamiento) .and. equipamiento >= 0.0_8 .and. &
         ieee_is_finite(altura) .and. altura > 0.0_8
  end function datos_validos

  function calcular_aceleracion(v, beta, peso, g) result(aceleracion)
    real(kind=8), intent(in) :: v, beta, peso, g
    real(kind=8) :: aceleracion

    aceleracion = g - (beta * g / peso) * v
  end function calcular_aceleracion

  function parametros_validos(beta, peso, altura, h, g) result(ok)
    real(kind=8), intent(in) :: beta, peso, altura, h, g
    logical :: ok

    ok = ieee_is_finite(beta) .and. beta >= 0.0_8 .and. &
         ieee_is_finite(peso) .and. peso > 0.0_8 .and. &
         ieee_is_finite(altura) .and. altura > 0.0_8 .and. &
         ieee_is_finite(h) .and. h > 0.0_8 .and. &
         ieee_is_finite(g) .and. g > 0.0_8
  end function parametros_validos

  subroutine avanzar_estado(v, x, beta, peso, h, g, v_siguiente, x_siguiente)
    real(kind=8), intent(in) :: v, x, beta, peso, h, g
    real(kind=8), intent(out) :: v_siguiente, x_siguiente
    real(kind=8) :: k1v, k2v, k3v, k4v, k1x, k2x, k3x, k4x

    k1v = calcular_aceleracion(v, beta, peso, g)
    k1x = v
    k2v = calcular_aceleracion(v + 0.5_8 * h * k1v, beta, peso, g)
    k2x = v + 0.5_8 * h * k1v
    k3v = calcular_aceleracion(v + 0.5_8 * h * k2v, beta, peso, g)
    k3x = v + 0.5_8 * h * k2v
    k4v = calcular_aceleracion(v + h * k3v, beta, peso, g)
    k4x = v + h * k3v
    v_siguiente = v + (h / 6.0_8) * (k1v + 2.0_8*k2v + 2.0_8*k3v + k4v)
    x_siguiente = x + (h / 6.0_8) * (k1x + 2.0_8*k2x + 2.0_8*k3x + k4x)
  end subroutine avanzar_estado

  function interpolar_velocidad(v, x, v_siguiente, x_siguiente, altura) result(v_final)
    real(kind=8), intent(in) :: v, x, v_siguiente, x_siguiente, altura
    real(kind=8) :: v_final, fraccion

    fraccion = (altura - x) / (x_siguiente - x)
    v_final = v + fraccion * (v_siguiente - v)
  end function interpolar_velocidad

  function simular_caida(beta, peso, altura, h, g, velocidad_final) result(ok)
    real(kind=8), intent(in) :: beta, peso, altura, h, g
    real(kind=8), intent(out) :: velocidad_final
    logical :: ok
    integer(kind=8), parameter :: max_pasos = 10000000_8
    integer(kind=8) :: pasos
    real(kind=8) :: v, x, v_siguiente, x_siguiente

    ok = .false.
    velocidad_final = 0.0_8
    if (.not. parametros_validos(beta, peso, altura, h, g)) return

    v = 0.0_8
    x = 0.0_8
    do pasos = 1_8, max_pasos
      call avanzar_estado(v, x, beta, peso, h, g, v_siguiente, x_siguiente)
      if (.not. ieee_is_finite(v_siguiente) .or. &
          .not. ieee_is_finite(x_siguiente) .or. x_siguiente <= x) return
      if (x_siguiente >= altura) then
        velocidad_final = interpolar_velocidad(v, x, v_siguiente, &
                                                x_siguiente, altura)
        ok = ieee_is_finite(velocidad_final)
        return
      end if
      v = v_siguiente
      x = x_siguiente
    end do
  end function simular_caida

  subroutine preparar_intervalo_beta(peso, altura, objetivo, h, g, bajo, alto, ok)
    real(kind=8), intent(in) :: peso, altura, objetivo, h, g
    real(kind=8), intent(out) :: bajo, alto
    logical, intent(out) :: ok
    real(kind=8) :: velocidad_baja, velocidad_alta
    logical :: simulacion_ok

    bajo = 0.0_8
    alto = 2.0_8 * peso / objetivo
    ok = .false.
    if (.not. ieee_is_finite(alto)) return
    simulacion_ok = simular_caida(bajo, peso, altura, h, g, velocidad_baja)
    if (.not. simulacion_ok) return
    simulacion_ok = simular_caida(alto, peso, altura, h, g, velocidad_alta)
    if (.not. simulacion_ok) return
    ok = velocidad_baja >= objetivo .and. velocidad_alta <= objetivo
  end subroutine preparar_intervalo_beta

  subroutine refinar_beta(peso, altura, objetivo, tol, g, h, bajo, alto, &
                          beta_resultado, v_verificada, ok)
    real(kind=8), intent(in) :: peso, altura, objetivo, tol, g, h
    real(kind=8), intent(inout) :: bajo, alto
    real(kind=8), intent(out) :: beta_resultado, v_verificada
    logical, intent(out) :: ok
    real(kind=8) :: beta_medio, v_media
    integer :: iteracion
    logical :: simulacion_ok

    ok = .false.
    beta_resultado = 0.0_8
    v_verificada = 0.0_8
    do iteracion = 1, 100
      beta_medio = bajo + (alto - bajo) / 2.0_8
      simulacion_ok = simular_caida(beta_medio, peso, altura, h, g, v_media)
      if (.not. simulacion_ok) return
      if (abs(v_media - objetivo) <= tol) then
        beta_resultado = beta_medio
        v_verificada = v_media
        ok = .true.
        return
      end if
      if (v_media > objetivo) then
        bajo = beta_medio
      else
        alto = beta_medio
      end if
    end do
  end subroutine refinar_beta

  subroutine encontrar_beta(peso, altura, objetivo, tol, g, h, beta_resultado, &
                            v_verificada, ok)
    real(kind=8), intent(in) :: peso, altura, objetivo, tol, g, h
    real(kind=8), intent(out) :: beta_resultado, v_verificada
    logical, intent(out) :: ok
    real(kind=8) :: bajo, alto

    ok = .false.
    beta_resultado = 0.0_8
    v_verificada = 0.0_8
    if (.not. ieee_is_finite(objetivo) .or. objetivo <= 0.0_8 .or. &
        .not. ieee_is_finite(tol) .or. tol <= 0.0_8) return
    call preparar_intervalo_beta(peso, altura, objetivo, h, g, bajo, alto, ok)
    if (.not. ok) return
    call refinar_beta(peso, altura, objetivo, tol, g, h, bajo, alto, &
                      beta_resultado, v_verificada, ok)
  end subroutine encontrar_beta

  subroutine mostrar_resultados(peso, beta, impacto, objetivo, tol)
    real(kind=8), intent(in) :: peso, beta, impacto, objetivo, tol

    write(*, *)
    write(*, '(A,F14.6,A)') 'Peso total W: ', peso, ' N'
    write(*, '(A,F16.10,A)') 'Beta: ', beta, ' kg/s (equivalente a N*s/m)'
    write(*, '(A,F12.8,A,F12.6,A)') 'Velocidad de impacto: ', impacto, &
         ' m/s (', impacto * 3.6_8, ' km/h)'
    write(*, '(A,F12.8,A,F8.4,A)') 'Velocidad objetivo: ', objetivo, &
         ' m/s (tolerancia ', tol, ' m/s)'
  end subroutine mostrar_resultados

end program caida_paracaidista
