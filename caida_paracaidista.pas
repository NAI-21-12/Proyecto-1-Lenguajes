program CaidaParacaidista;

{$mode objfpc}{$H+}

uses
  Math, SysUtils;

const
  Gravedad = 9.81;
  Paso = 0.01;
  VelocidadObjetivo = 8.0 * 1000.0 / 3600.0;
  Tolerancia = 0.0001;
  MaxPasos = 10000000;

type
  TEstado = record
    velocidad: Double;
    posicion: Double;
  end;

function leer_valor(const mensaje, error: String; var valor: Double): Boolean;
var
  entrada: String;
begin
  Write(mensaje);
  ReadLn(entrada);
  Result := TryStrToFloat(Trim(entrada), valor);
  if not Result then
    WriteLn(ErrOutput, error);
end;

function leer_datos(var masa, equipamiento, altura: Double): Boolean;
begin
  if not leer_valor('Masa del paracaidista (kg): ',
    'Entrada no valida para la masa del paracaidista.', masa) then
    Exit(False);
  if not leer_valor('Masa de la impedimenta/equipamiento (kg): ',
    'Entrada no valida para la masa del equipamiento.', equipamiento) then
    Exit(False);
  Result := leer_valor('Altura de salto (m): ',
    'Entrada no valida para la altura.', altura);
end;

function datos_validos(masa, equipamiento, altura: Double): Boolean;
begin
  Result := not IsNan(masa) and not IsInfinite(masa) and (masa > 0.0) and
    not IsNan(equipamiento) and not IsInfinite(equipamiento) and
    (equipamiento >= 0.0) and not IsNan(altura) and not IsInfinite(altura) and
    (altura > 0.0);
end;

function calcular_aceleracion(v, beta, peso, g: Double): Double;
begin
  Result := g - (beta * g / peso) * v;
end;

function parametros_validos(beta, peso, altura, h, g: Double): Boolean;
begin
  Result := not IsNan(beta) and not IsInfinite(beta) and (beta >= 0.0) and
    not IsNan(peso) and not IsInfinite(peso) and (peso > 0.0) and
    not IsNan(altura) and not IsInfinite(altura) and (altura > 0.0) and
    not IsNan(h) and not IsInfinite(h) and (h > 0.0) and
    not IsNan(g) and not IsInfinite(g) and (g > 0.0);
end;

function avanzar_estado(estado: TEstado; beta, peso, h, g: Double): TEstado;
var
  k1v, k2v, k3v, k4v: Double;
  k1x, k2x, k3x, k4x: Double;
begin
  k1v := calcular_aceleracion(estado.velocidad, beta, peso, g);
  k1x := estado.velocidad;
  k2v := calcular_aceleracion(estado.velocidad + 0.5 * h * k1v, beta, peso, g);
  k2x := estado.velocidad + 0.5 * h * k1v;
  k3v := calcular_aceleracion(estado.velocidad + 0.5 * h * k2v, beta, peso, g);
  k3x := estado.velocidad + 0.5 * h * k2v;
  k4v := calcular_aceleracion(estado.velocidad + h * k3v, beta, peso, g);
  k4x := estado.velocidad + h * k3v;
  Result.velocidad := estado.velocidad + (h / 6.0) *
    (k1v + 2.0 * k2v + 2.0 * k3v + k4v);
  Result.posicion := estado.posicion + (h / 6.0) *
    (k1x + 2.0 * k2x + 2.0 * k3x + k4x);
end;

function interpolar_velocidad(actual, siguiente: TEstado;
  altura: Double): Double;
var
  fraccion: Double;
begin
  fraccion := (altura - actual.posicion) /
    (siguiente.posicion - actual.posicion);
  Result := actual.velocidad +
    fraccion * (siguiente.velocidad - actual.velocidad);
end;

function simular_caida(beta, peso, altura, h, g: Double;
  var velocidad_impacto: Double): Boolean;
var
  estado, siguiente: TEstado;
  pasos: Int64;
begin
  Result := False;
  if not parametros_validos(beta, peso, altura, h, g) then
    Exit;

  estado.velocidad := 0.0;
  estado.posicion := 0.0;
  pasos := 0;
  while (estado.posicion < altura) and (pasos < MaxPasos) do
  begin
    siguiente := avanzar_estado(estado, beta, peso, h, g);
    if IsNan(siguiente.velocidad) or IsInfinite(siguiente.velocidad) or
       IsNan(siguiente.posicion) or IsInfinite(siguiente.posicion) or
       (siguiente.posicion <= estado.posicion) then
      Exit;
    if siguiente.posicion >= altura then
    begin
      velocidad_impacto := interpolar_velocidad(estado, siguiente, altura);
      Result := not IsNan(velocidad_impacto) and
        not IsInfinite(velocidad_impacto);
      Exit;
    end;
    estado := siguiente;
    Inc(pasos);
  end;
end;

function preparar_intervalo_beta(peso, altura, objetivo, h, g: Double;
  var bajo, alto: Double): Boolean;
var
  velocidad_baja, velocidad_alta: Double;
begin
  Result := False;
  bajo := 0.0;
  alto := 2.0 * peso / objetivo;
  if IsNan(alto) or IsInfinite(alto) then
    Exit;
  if not simular_caida(bajo, peso, altura, h, g, velocidad_baja) then
    Exit;
  if not simular_caida(alto, peso, altura, h, g, velocidad_alta) then
    Exit;
  Result := (velocidad_baja >= objetivo) and (velocidad_alta <= objetivo);
end;

function refinar_beta(peso, altura, objetivo, tolerancia, h, g: Double;
  bajo, alto: Double; var beta, velocidad: Double): Boolean;
var
  medio, velocidad_media: Double;
  iteracion: Integer;
begin
  Result := False;
  for iteracion := 1 to 100 do
  begin
    medio := bajo + (alto - bajo) / 2.0;
    if not simular_caida(medio, peso, altura, h, g, velocidad_media) then
      Exit;
    if Abs(velocidad_media - objetivo) <= tolerancia then
    begin
      beta := medio;
      velocidad := velocidad_media;
      Result := True;
      Exit;
    end;
    if velocidad_media > objetivo then
      bajo := medio
    else
      alto := medio;
  end;
end;

function encontrar_beta(peso, altura, objetivo, tolerancia, g, h: Double;
  var beta, velocidad: Double): Boolean;
var
  bajo, alto: Double;
begin
  Result := False;
  if IsNan(objetivo) or IsInfinite(objetivo) or (objetivo <= 0.0) or
     IsNan(tolerancia) or IsInfinite(tolerancia) or (tolerancia <= 0.0) then
    Exit;
  if not preparar_intervalo_beta(peso, altura, objetivo, h, g, bajo, alto) then
    Exit;
  Result := refinar_beta(peso, altura, objetivo, tolerancia, h, g,
    bajo, alto, beta, velocidad);
end;

procedure mostrar_resultados(peso, beta, impacto, objetivo, tolerancia: Double);
begin
  WriteLn;
  WriteLn('Peso total W: ', peso:0:6, ' N');
  WriteLn('Beta: ', beta:0:10, ' kg/s (equivalente a N*s/m)');
  WriteLn('Velocidad de impacto: ', impacto:0:8, ' m/s (',
    (impacto * 3.6):0:6, ' km/h)');
  WriteLn('Velocidad objetivo: ', objetivo:0:8,
    ' m/s (tolerancia ', tolerancia:0:4, ' m/s)');
end;

procedure ejecutar;
var
  masa, equipamiento, altura, peso: Double;
  beta, velocidad_impacto: Double;
begin
  if not leer_datos(masa, equipamiento, altura) then
    Halt(1);
  if not datos_validos(masa, equipamiento, altura) then
  begin
    WriteLn(ErrOutput, 'Las masas y la altura deben ser positivas ',
      '(el equipamiento puede ser cero).');
    Halt(1);
  end;

  peso := (masa + equipamiento) * Gravedad;
  if IsNan(peso) or IsInfinite(peso) or
     not encontrar_beta(peso, altura, VelocidadObjetivo, Tolerancia,
       Gravedad, Paso, beta, velocidad_impacto) then
  begin
    WriteLn(ErrOutput, 'No se pudo encontrar beta: revise los datos ',
      'o los limites de simulacion.');
    Halt(1);
  end;
  mostrar_resultados(peso, beta, velocidad_impacto,
    VelocidadObjetivo, Tolerancia);
end;

begin
  ejecutar;
end.
