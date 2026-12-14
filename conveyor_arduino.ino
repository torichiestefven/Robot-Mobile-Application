// Motor conveyor lewat L298N. Perintah serial: '1' = nyala, '0' = mati
const int ENA = 9;   // PWM kecepatan (kabel ENA)
const int IN1 = 7;
const int IN2 = 8;
const int KECEPATAN = 180; // 0 sampai 255

void setMotor(bool on) {
  if (on) {
    digitalWrite(IN1, HIGH);
    digitalWrite(IN2, LOW);
    analogWrite(ENA, KECEPATAN);
  } else {
    digitalWrite(IN1, LOW);
    digitalWrite(IN2, LOW);
    analogWrite(ENA, 0);
  }
}

void setup() {
  pinMode(ENA, OUTPUT);
  pinMode(IN1, OUTPUT);
  pinMode(IN2, OUTPUT);
  setMotor(false); // pastikan mati saat awal
  Serial.begin(9600);
}

void loop() {
  if (Serial.available() > 0) {
    char c = Serial.read();
    if (c == '1') setMotor(true);
    else if (c == '0') setMotor(false);
  }
}
