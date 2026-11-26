program caida_paracaidista
  use, intrinsic :: ieee_arithmetic, only: ieee_is_finite
  implicit none

  real(kind=8), parameter :: gravedad = 9.81_8
  real(kind=8), parameter :: paso = 0.01_8
  real(kind=8), parameter :: velocidad_objetivo = 8.0_8 * 1000.0_8 / 3600.0_8
  real(kind=8), parameter :: tolerancia = 0.0001_8
  real(kind=8) :: masa_paracaidista, masa_equipamiento, altura_salto
  real(kind=8) :: peso_total, beta, velocidad_impacto
  integer :: ios
  logical :: encontrado

  write(*, '(A)', advance='no') 'Masa del paracaidista (kg): '
  read(*, *, iostat=ios) masa_paracaidista
  if (ios /= 0) then
    write(*, '(A)') 'Entrada no valida para la masa del paracaidista.'
    stop 1
  end if

  write(*, '(A)', advance='no') 'Masa de la impedimenta/equipamiento (kg): '
  read(*, *, iostat=ios) masa_equipamiento
  if (ios /= 0) then
    write(*, '(A)') 'Entrada no valida para la masa del equipamiento.'
    stop 1
  end if

  write(*, '(A)', advance='no') 'Altura de salto (m): '
  read(*, *, iostat=ios) altura_salto
  if (ios /= 0) then
    write(*, '(A)') 'Entrada no valida para la altura.'
    stop 1
  end if

  if (.not. ieee_is_finite(masa_paracaidista) .or. masa_paracaidista <= 0.0_8 .or. &
      .not. ieee_is_finite(masa_equipamiento) .or. masa_equipamiento < 0.0_8 .or. &
      .not. ieee_is_finite(altura_salto) .or. altura_salto <= 0.0_8) then
    write(*, '(A)') 'Las masas y la altura deben ser positivas (el equipamiento puede ser cero).'
    stop 1
  end if

  peso_total = (masa_paracaidista + masa_equipamiento) * gravedad
  if (.not. ieee_is_finite(peso_total)) then
    write(*, '(A)') 'El peso total excede el rango numerico permitido.'
    stop 1
  end if

  call encontrar_beta(peso_total, altura_salto, velocidad_objetivo, &
                      tolerancia, gravedad, paso, beta, velocidad_impacto, encontrado)
  if (.not. encontrado) then
    write(*, '(A)') 'No se pudo encontrar beta: revise los datos o los limites de simulacion.'
    stop 1
  end if

  write(*, *)
  write(*, '(A,F14.6,A)') 'Peso total W: ', peso_total, ' N'
  write(*, '(A,F16.10,A)') 'Beta: ', beta, ' kg/s (equivalente a N*s/m)'
  write(*, '(A,F12.8,A,F12.6,A)') 'Velocidad de impacto: ', velocidad_impacto, &
       ' m/s (', velocidad_impacto * 3.6_8, ' km/h)'
  write(*, '(A,F12.8,A,F8.4,A)') 'Velocidad objetivo: ', velocidad_objetivo, &
       ' m/s (tolerancia ', tolerancia, ' m/s)'

contains

  function calcular_aceleracion(v, beta_local, W, g) result(aceleracion)
    real(kind=8), intent(in) :: v, beta_local, W, g
    real(kind=8) :: aceleracion

    ! dv/dt = g - (beta*g/W)*v
    aceleracion = g - (beta_local * g / W) * v
  end function calcular_aceleracion

  function simular_caida(beta_local, W, altura, h, g, velocidad_final) result(ok)
    real(kind=8), intent(in) :: beta_local, W, altura, h, g
    real(kind=8), intent(out) :: velocidad_final
    logical :: ok
    integer(kind=8), parameter :: max_pasos = 10000000_8
    integer(kind=8) :: pasos
    real(kind=8) :: v, x
    real(kind=8) :: k1v, k2v, k3v, k4v, k1x, k2x, k3x, k4x
    real(kind=8) :: v_siguiente, x_siguiente, fraccion

    ok = .false.
    velocidad_final = 0.0_8
    if (.not. ieee_is_finite(beta_local) .or. beta_local < 0.0_8 .or. &
        .not. ieee_is_finite(W) .or. W <= 0.0_8 .or. &
        .not. ieee_is_finite(altura) .or. altura <= 0.0_8 .or. &
        .not. ieee_is_finite(h) .or. h <= 0.0_8 .or. &
        .not. ieee_is_finite(g) .or. g <= 0.0_8) return

    v = 0.0_8
    x = 0.0_8
    do pasos = 1_8, max_pasos
      ! Un paso RK4 acoplado para dv/dt y dx/dt = v.
      k1v = calcular_aceleracion(v, beta_local, W, g)
      k1x = v
      k2v = calcular_aceleracion(v + 0.5_8 * h * k1v, beta_local, W, g)
      k2x = v + 0.5_8 * h * k1v
      k3v = calcular_aceleracion(v + 0.5_8 * h * k2v, beta_local, W, g)
      k3x = v + 0.5_8 * h * k2v
      k4v = calcular_aceleracion(v + h * k3v, beta_local, W, g)
      k4x = v + h * k3v
      v_siguiente = v + (h / 6.0_8) * (k1v + 2.0_8*k2v + 2.0_8*k3v + k4v)
      x_siguiente = x + (h / 6.0_8) * (k1x + 2.0_8*k2x + 2.0_8*k3x + k4x)

      if (.not. ieee_is_finite(v_siguiente) .or. &
          .not. ieee_is_finite(x_siguiente) .or. x_siguiente <= x) return

      if (x_siguiente >= altura) then
        ! Interpola linealmente dentro del ultimo paso.
        fraccion = (altura - x) / (x_siguiente - x)
        velocidad_final = v + fraccion * (v_siguiente - v)
        ok = ieee_is_finite(velocidad_final)
        return
      end if

      v = v_siguiente
      x = x_siguiente
    end do
  end function simular_caida

  subroutine encontrar_beta(W, altura, v_objetivo, tol, g, h, beta_resultado, &
                            v_verificada, ok)
    real(kind=8), intent(in) :: W, altura, v_objetivo, tol, g, h
    real(kind=8), intent(out) :: beta_resultado, v_verificada
    logical, intent(out) :: ok
    real(kind=8) :: beta_bajo, beta_alto, beta_medio
    real(kind=8) :: v_baja, v_alta, v_media
    integer :: iteracion
    logical :: simulacion_ok

    ok = .false.
    beta_resultado = 0.0_8
    v_verificada = 0.0_8
    if (.not. ieee_is_finite(v_objetivo) .or. v_objetivo <= 0.0_8 .or. &
        .not. ieee_is_finite(tol) .or. tol <= 0.0_8) return

    ! beta=0 da la cota superior; 2W/v_objetivo, la cota inferior.
    beta_bajo = 0.0_8
    beta_alto = 2.0_8 * W / v_objetivo
    if (.not. ieee_is_finite(beta_alto)) return
    simulacion_ok = simular_caida(beta_bajo, W, altura, h, g, v_baja)
    if (.not. simulacion_ok) return
    simulacion_ok = simular_caida(beta_alto, W, altura, h, g, v_alta)
    if (.not. simulacion_ok) return
    if (v_baja < v_objetivo .or. v_alta > v_objetivo) return

    do iteracion = 1, 100
      beta_medio = beta_bajo + (beta_alto - beta_bajo) / 2.0_8
      simulacion_ok = simular_caida(beta_medio, W, altura, h, g, v_media)
      if (.not. simulacion_ok) return
      if (abs(v_media - v_objetivo) <= tol) then
        beta_resultado = beta_medio
        v_verificada = v_media
        ok = .true.
        return
      end if

      if (v_media > v_objetivo) then
        beta_bajo = beta_medio
      else
        beta_alto = beta_medio
      end if
    end do
  end subroutine encontrar_beta

end program caida_paracaidista
