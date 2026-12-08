import Text.Read (readMaybe)

type Estado = (Double, Double)

type Derivada = (Double, Double)

gravedad :: Double
gravedad = 9.81

paso :: Double
paso = 0.01

velocidadObjetivo :: Double
velocidadObjetivo = 8.0 * 1000.0 / 3600.0

tolerancia :: Double
tolerancia = 0.0001

maxPasos :: Int
maxPasos = 10000000

maxIteraciones :: Int
maxIteraciones = 100

esFinito :: Double -> Bool
esFinito valor = not (isNaN valor || isInfinite valor)

calcular_aceleracion :: Double -> Double -> Double -> Double -> Double
calcular_aceleracion velocidad beta peso gravedadLocal =
  gravedadLocal - (beta * gravedadLocal / peso) * velocidad

derivada :: Double -> Double -> Double -> Estado -> Derivada
derivada beta peso gravedadLocal (velocidad, _) =
  (calcular_aceleracion velocidad beta peso gravedadLocal, velocidad)

sumarPaso :: Estado -> Derivada -> Double -> Estado
sumarPaso (velocidad, posicion) (dv, dx) factor =
  (velocidad + factor * dv, posicion + factor * dx)

avanzarEstado :: Double -> Double -> Double -> Double -> Estado -> Estado
avanzarEstado beta peso h gravedadLocal estado =
  let k1 = derivada beta peso gravedadLocal estado
      k2 = derivada beta peso gravedadLocal (sumarPaso estado k1 (h / 2.0))
      k3 = derivada beta peso gravedadLocal (sumarPaso estado k2 (h / 2.0))
      k4 = derivada beta peso gravedadLocal (sumarPaso estado k3 h)
      combinar :: Derivada -> Derivada -> Derivada -> Derivada -> Derivada
      combinar (dv1, dx1) (dv2, dx2) (dv3, dx3) (dv4, dx4) =
        ( (dv1 + 2.0 * dv2 + 2.0 * dv3 + dv4) / 6.0
        , (dx1 + 2.0 * dx2 + 2.0 * dx3 + dx4) / 6.0
        )
      (mediaDv, mediaDx) = combinar k1 k2 k3 k4
   in sumarPaso estado (mediaDv, mediaDx) h

simular_caida ::
  Double -> Double -> Double -> Double -> Double -> Maybe Double
simular_caida beta peso altura h gravedadLocal
  | not (all esFinito [beta, peso, altura, h, gravedadLocal]) =
      Nothing
  | beta < 0.0 || peso <= 0.0 || altura <= 0.0 || h <= 0.0
      || gravedadLocal <= 0.0 =
      Nothing
  | otherwise = avanzar 0 (0.0, 0.0)
  where
    avanzar :: Int -> Estado -> Maybe Double
    avanzar pasos estado@(velocidad, posicion)
      | pasos >= maxPasos = Nothing
      | otherwise =
          let siguiente@(velocidadSiguiente, posicionSiguiente) =
                avanzarEstado beta peso h gravedadLocal estado
           in velocidadSiguiente
                `seq` posicionSiguiente
                `seq` if not (esFinito velocidadSiguiente
                              && esFinito posicionSiguiente)
                  || posicionSiguiente <= posicion
                  then Nothing
                  else
                    if posicionSiguiente >= altura
                      then
                        let fraccion =
                              (altura - posicion)
                                / (posicionSiguiente - posicion)
                            impacto =
                              velocidad
                                + fraccion * (velocidadSiguiente - velocidad)
                         in if esFinito impacto then Just impacto else Nothing
                      else avanzar (pasos + 1) siguiente

encontrar_beta ::
  Double -> Double -> Double -> Double -> Double -> Maybe (Double, Double)
encontrar_beta peso altura objetivo toleranciaLocal gravedadLocal
  | not (all esFinito [peso, altura, objetivo, toleranciaLocal, gravedadLocal]) =
      Nothing
  | peso <= 0.0 || altura <= 0.0 || objetivo <= 0.0
      || toleranciaLocal <= 0.0 || gravedadLocal <= 0.0 =
      Nothing
  | otherwise = do
      let betaBajo = 0.0
          betaAlto = 2.0 * peso / objetivo
      if esFinito betaAlto
        then do
          velocidadBaja <- simular_caida betaBajo peso altura paso gravedadLocal
          velocidadAlta <- simular_caida betaAlto peso altura paso gravedadLocal
          if velocidadBaja >= objetivo && velocidadAlta <= objetivo
            then bisecar 0 betaBajo betaAlto
            else Nothing
        else Nothing
  where
    bisecar :: Int -> Double -> Double -> Maybe (Double, Double)
    bisecar iteracion bajo alto
      | iteracion >= maxIteraciones = Nothing
      | otherwise = do
          let medio = bajo + (alto - bajo) / 2.0
          velocidad <- simular_caida medio peso altura paso gravedadLocal
          if abs (velocidad - objetivo) <= toleranciaLocal
            then Just (medio, velocidad)
            else
              if velocidad > objetivo
                then bisecar (iteracion + 1) medio alto
                else bisecar (iteracion + 1) bajo medio

leerNumero :: String -> IO (Maybe Double)
leerNumero mensaje = do
  putStr mensaje
  linea <- getLine
  return $ do
    valor <- readMaybe linea
    if esFinito valor then Just valor else Nothing

mostrarResultados :: Double -> Double -> Double -> IO ()
mostrarResultados peso beta impacto = do
  putStrLn ""
  putStrLn $ "Peso total W: " ++ show peso ++ " N"
  putStrLn $ "Beta: " ++ show beta ++ " kg/s (equivalente a N*s/m)"
  putStrLn $
    "Velocidad de impacto: "
      ++ show impacto
      ++ " m/s ("
      ++ show (impacto * 3.6)
      ++ " km/h)"
  putStrLn $
    "Velocidad objetivo: "
      ++ show velocidadObjetivo
      ++ " m/s (tolerancia "
      ++ show tolerancia
      ++ " m/s)"

main :: IO ()
main = do
  masaLeida <- leerNumero "Masa del paracaidista (kg): "
  equipamientoLeido <- leerNumero "Masa de la impedimenta/equipamiento (kg): "
  alturaLeida <- leerNumero "Altura de salto (m): "
  case (masaLeida, equipamientoLeido, alturaLeida) of
    (Just masa, Just equipamiento, Just altura)
      | masa > 0.0 && equipamiento >= 0.0 && altura > 0.0 -> do
          let peso = (masa + equipamiento) * gravedad
          if esFinito peso
            then
              case encontrar_beta peso altura velocidadObjetivo tolerancia gravedad of
                Just (beta, impacto) -> mostrarResultados peso beta impacto
                Nothing ->
                  putStrLn
                    "No se pudo encontrar beta: revise los datos o los limites de simulacion."
            else putStrLn "El peso total excede el rango numerico permitido."
    _ ->
      putStrLn
        "Entrada no valida: las masas deben ser positivas (el equipamiento puede ser cero) y la altura debe ser positiva."
