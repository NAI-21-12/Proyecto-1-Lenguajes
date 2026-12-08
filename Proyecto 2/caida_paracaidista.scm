(import (scheme base)
        (scheme read)
        (scheme write)
        (scheme process-context))

(define gravedad 9.81)
(define paso 0.01)
(define velocidad_objetivo (* 8.0 (/ 1000.0 3600.0)))
(define tolerancia 0.0001)
(define max_pasos 10000000)
(define max_iteraciones 100)
(define max_double 1.7976931348623157e308)

(define (numero-real-finito? valor)
  (and (real? valor)
       (= valor valor)
       (<= (abs valor) max_double)))

;; Calcula dv/dt para el modelo de resistencia lineal del aire.
(define (calcular_aceleracion velocidad beta peso gravedad-local)
  (- gravedad-local
     (* (/ (* beta gravedad-local) peso) velocidad)))

(define (combinar_estado estado derivada factor)
  (cons (+ (car estado) (* factor (car derivada)))
        (+ (cdr estado) (* factor (cdr derivada)))))

(define (derivada_estado estado beta peso gravedad-local)
  (cons (calcular_aceleracion (car estado) beta peso gravedad-local)
        (car estado)))

;; Avanza velocidad y posicion conjuntamente con un paso clasico de RK4.
(define (avanzar_estado estado beta peso h gravedad-local)
  (let* ((k1 (derivada_estado estado beta peso gravedad-local))
         (k2 (derivada_estado
              (combinar_estado estado k1 (/ h 2.0))
              beta peso gravedad-local))
         (k3 (derivada_estado
              (combinar_estado estado k2 (/ h 2.0))
              beta peso gravedad-local))
         (k4 (derivada_estado
              (combinar_estado estado k3 h)
              beta peso gravedad-local))
         (media (cons
                 (/ (+ (car k1) (* 2.0 (car k2))
                       (* 2.0 (car k3)) (car k4))
                    6.0)
                 (/ (+ (cdr k1) (* 2.0 (cdr k2))
                       (* 2.0 (cdr k3)) (cdr k4))
                    6.0))))
    (combinar_estado estado media h)))

;; Devuelve la velocidad de impacto o #f si la simulacion no puede completarse.
(define (simular_caida beta peso altura h gravedad-local)
  (if (not (and (numero-real-finito? beta)
                (numero-real-finito? peso)
                (numero-real-finito? altura)
                (numero-real-finito? h)
                (numero-real-finito? gravedad-local)
                (>= beta 0.0)
                (> peso 0.0)
                (> altura 0.0)
                (> h 0.0)
                (> gravedad-local 0.0)))
      #f
      (let loop ((estado (cons 0.0 0.0))
                 (pasos 0))
        (if (>= pasos max_pasos)
            #f
            (let* ((siguiente
                    (avanzar_estado estado beta peso h gravedad-local))
                   (velocidad (car estado))
                   (posicion (cdr estado))
                   (velocidad-siguiente (car siguiente))
                   (posicion-siguiente (cdr siguiente)))
              (if (not (and (numero-real-finito? velocidad-siguiente)
                            (numero-real-finito? posicion-siguiente)
                            (> posicion-siguiente posicion)))
                  #f
                  (if (>= posicion-siguiente altura)
                      (let* ((fraccion
                              (/ (- altura posicion)
                                 (- posicion-siguiente posicion)))
                             (impacto
                              (+ velocidad
                                 (* fraccion
                                    (- velocidad-siguiente velocidad)))))
                        (if (numero-real-finito? impacto) impacto #f))
                      (loop siguiente (+ pasos 1)))))))))

;; La biseccion reduce el intervalo de beta hasta satisfacer la tolerancia.
(define (encontrar_beta peso altura v_objetivo tolerancia-local gravedad-local)
  (if (not (and (numero-real-finito? peso)
                (numero-real-finito? altura)
                (numero-real-finito? v_objetivo)
                (numero-real-finito? tolerancia-local)
                (numero-real-finito? gravedad-local)
                (> peso 0.0)
                (> altura 0.0)
                (> v_objetivo 0.0)
                (> tolerancia-local 0.0)
                (> gravedad-local 0.0)))
      #f
      (let* ((beta-bajo 0.0)
             (beta-alto (/ (* 2.0 peso) v_objetivo))
             (velocidad-baja
              (simular_caida beta-bajo peso altura paso gravedad-local))
             (velocidad-alta
              (simular_caida beta-alto peso altura paso gravedad-local)))
        (if (not (and (numero-real-finito? beta-alto)
                      velocidad-baja
                      velocidad-alta
                      (>= velocidad-baja v_objetivo)
                      (<= velocidad-alta v_objetivo)))
            #f
            (let bisecar ((bajo beta-bajo)
                          (alto beta-alto)
                          (iteracion 0))
              (if (>= iteracion max_iteraciones)
                  #f
                  (let* ((medio (+ bajo (/ (- alto bajo) 2.0)))
                         (velocidad
                          (simular_caida medio peso altura paso gravedad-local)))
                    (if (not velocidad)
                        #f
                        (if (<= (abs (- velocidad v_objetivo))
                                tolerancia-local)
                            (list medio velocidad)
                            (if (> velocidad v_objetivo)
                                (bisecar medio alto (+ iteracion 1))
                                (bisecar bajo medio (+ iteracion 1))))))))))))

(define (leer-numero mensaje)
  (display mensaje)
  (let ((valor (read)))
    (if (and (not (eof-object? valor))
             (numero-real-finito? valor))
        (exact->inexact valor)
        #f)))

(define (mostrar-resultados peso beta impacto)
  (newline)
  (display "Peso total W: ")
  (display peso)
  (display " N")
  (newline)
  (display "Beta: ")
  (display beta)
  (display " kg/s (equivalente a N*s/m)")
  (newline)
  (display "Velocidad de impacto: ")
  (display impacto)
  (display " m/s (")
  (display (* impacto 3.6))
  (display " km/h)")
  (newline)
  (display "Velocidad objetivo: ")
  (display velocidad_objetivo)
  (display " m/s (tolerancia ")
  (display tolerancia)
  (display " m/s)")
  (newline))

(define (main)
  (let* ((masa (leer-numero "Masa del paracaidista (kg): "))
         (equipamiento (leer-numero "Masa de la impedimenta/equipamiento (kg): "))
         (altura (leer-numero "Altura de salto (m): ")))
    (if (and masa equipamiento altura
             (> masa 0.0)
             (>= equipamiento 0.0)
             (> altura 0.0))
        (let ((peso (* (+ masa equipamiento) gravedad)))
          (if (numero-real-finito? peso)
              (let ((resultado
                     (encontrar_beta peso altura velocidad_objetivo
                                     tolerancia gravedad)))
                (if resultado
                    (mostrar-resultados peso (car resultado) (cadr resultado))
                    (begin
                      (display "No se pudo encontrar beta: revise los datos o los limites de simulacion.")
                      (newline)
                      (exit 1))))
              (begin
                (display "El peso total excede el rango numerico permitido.")
                (newline)
                (exit 1)))
        (begin
          (display "Entrada no valida: las masas deben ser positivas (el equipamiento puede ser cero) y la altura debe ser positiva.")
          (newline)
          (exit 1))))))

(main)
