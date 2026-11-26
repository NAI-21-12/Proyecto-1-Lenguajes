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

function calcular_aceleracion(v, beta, W, g: Double): Double;
begin
  { dv/dt = g - (beta*g/W)*v }
  Result := g - (beta * g / W) * v;
end;

function simular_caida(beta, W, altura_salto, h, g: Double;
  var velocidad_impacto: Double): Boolean;
var
  v, x: Double;
  k1v, k2v, k3v, k4v: Double;
  k1x, k2x, k3x, k4x: Double;
  v_siguiente, x_siguiente, fraccion: Double;
  pasos: Int64;
begin
  Result := False;
  if IsNan(beta) or IsInfinite(beta) or (beta < 0.0) or
     IsNan(W) or IsInfinite(W) or (W <= 0.0) or
     IsNan(altura_salto) or IsInfinite(altura_salto) or
     (altura_salto <= 0.0) or IsNan(h) or IsInfinite(h) or (h <= 0.0) or
     IsNan(g) or IsInfinite(g) or (g <= 0.0) then
    Exit;

  v := 0.0;
  x := 0.0;
  pasos := 0;
  while (x < altura_salto) and (pasos < MaxPasos) do
  begin
    { Un paso RK4 acoplado para dv/dt y dx/dt = v. }
    k1v := calcular_aceleracion(v, beta, W, g);
    k1x := v;
    k2v := calcular_aceleracion(v + 0.5 * h * k1v, beta, W, g);
    k2x := v + 0.5 * h * k1v;
    k3v := calcular_aceleracion(v + 0.5 * h * k2v, beta, W, g);
    k3x := v + 0.5 * h * k2v;
    k4v := calcular_aceleracion(v + h * k3v, beta, W, g);
    k4x := v + h * k3v;
    v_siguiente := v + (h / 6.0) *
      (k1v + 2.0 * k2v + 2.0 * k3v + k4v);
    x_siguiente := x + (h / 6.0) *
      (k1x + 2.0 * k2x + 2.0 * k3x + k4x);

    if IsNan(v_siguiente) or IsInfinite(v_siguiente) or
       IsNan(x_siguiente) or IsInfinite(x_siguiente) or
       (x_siguiente <= x) then
      Exit;

    if x_siguiente >= altura_salto then
    begin
      { Interpola linealmente dentro del ultimo paso. }
      fraccion := (altura_salto - x) / (x_siguiente - x);
      velocidad_impacto := v + fraccion * (v_siguiente - v);
      Result := not IsNan(velocidad_impacto) and
        not IsInfinite(velocidad_impacto);
      Exit;
    end;

    v := v_siguiente;
    x := x_siguiente;
    Inc(pasos);
  end;
end;

function encontrar_beta(W, altura_salto, v_objetivo, tolerancia, g, h: Double;
  var beta_encontrado, velocidad_verificada: Double): Boolean;
var
  beta_bajo, beta_alto, beta_medio: Double;
  v_baja, v_alta, v_media: Double;
  iteracion: Integer;
begin
  Result := False;
  if IsNan(v_objetivo) or IsInfinite(v_objetivo) or (v_objetivo <= 0.0) or
     IsNan(tolerancia) or IsInfinite(tolerancia) or (tolerancia <= 0.0) then
    Exit;

  { beta=0 da la cota superior de velocidad; 2W/v_objetivo la inferior. }
  beta_bajo := 0.0;
  beta_alto := 2.0 * W / v_objetivo;
  if IsNan(beta_alto) or IsInfinite(beta_alto) or
     not simular_caida(beta_bajo, W, altura_salto, h, g, v_baja) or
     not simular_caida(beta_alto, W, altura_salto, h, g, v_alta) or
     (v_baja < v_objetivo) or (v_alta > v_objetivo) then
    Exit;

  for iteracion := 1 to 100 do
  begin
    beta_medio := beta_bajo + (beta_alto - beta_bajo) / 2.0;
    if not simular_caida(beta_medio, W, altura_salto, h, g, v_media) then
      Exit;
    if Abs(v_media - v_objetivo) <= tolerancia then
    begin
      beta_encontrado := beta_medio;
      velocidad_verificada := v_media;
      Result := True;
      Exit;
    end;

    if v_media > v_objetivo then
      beta_bajo := beta_medio
    else
      beta_alto := beta_medio;
  end;
end;

procedure ejecutar;
var
  entrada: String;
  masa_paracaidista, masa_equipamiento, altura_salto, W: Double;
  beta, velocidad_impacto: Double;
begin
  Write('Masa del paracaidista (kg): ');
  ReadLn(entrada);
  if not TryStrToFloat(Trim(entrada), masa_paracaidista) then
  begin
    WriteLn(ErrOutput, 'Entrada no valida para la masa del paracaidista.');
    Halt(1);
  end;

  Write('Masa de la impedimenta/equipamiento (kg): ');
  ReadLn(entrada);
  if not TryStrToFloat(Trim(entrada), masa_equipamiento) then
  begin
    WriteLn(ErrOutput, 'Entrada no valida para la masa del equipamiento.');
    Halt(1);
  end;

  Write('Altura de salto (m): ');
  ReadLn(entrada);
  if not TryStrToFloat(Trim(entrada), altura_salto) then
  begin
    WriteLn(ErrOutput, 'Entrada no valida para la altura.');
    Halt(1);
  end;

  if IsNan(masa_paracaidista) or IsInfinite(masa_paracaidista) or
     (masa_paracaidista <= 0.0) or
     IsNan(masa_equipamiento) or IsInfinite(masa_equipamiento) or
     (masa_equipamiento < 0.0) or
     IsNan(altura_salto) or IsInfinite(altura_salto) or
     (altura_salto <= 0.0) then
  begin
    WriteLn(ErrOutput, 'Las masas y la altura deben ser positivas ',
      '(el equipamiento puede ser cero).');
    Halt(1);
  end;

  W := (masa_paracaidista + masa_equipamiento) * Gravedad;
  if IsNan(W) or IsInfinite(W) or
     not encontrar_beta(W, altura_salto, VelocidadObjetivo, Tolerancia,
       Gravedad, Paso, beta, velocidad_impacto) then
  begin
    WriteLn(ErrOutput, 'No se pudo encontrar beta: revise los datos ',
      'o los limites de simulacion.');
    Halt(1);
  end;

  WriteLn;
  WriteLn('Peso total W: ', W:0:6, ' N');
  WriteLn('Beta: ', beta:0:10, ' kg/s (equivalente a N*s/m)');
  WriteLn('Velocidad de impacto: ', velocidad_impacto:0:8, ' m/s (',
    (velocidad_impacto * 3.6):0:6, ' km/h)');
  WriteLn('Velocidad objetivo: ', VelocidadObjetivo:0:8,
    ' m/s (tolerancia ', Tolerancia:0:4, ' m/s)');
end;

begin
  ejecutar;
end.
