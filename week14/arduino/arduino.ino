
// ========================================
// Maker UNO - 像素鳥控制程式
// Joystick: VRx=A0, VRy=A1, SW=D3
// Buzzer: D8
// ========================================

const int JOY_X = A0;
const int JOY_Y = A1;
const int JOY_SW = 3;
const int BUZZER = 8;

unsigned long lastSendTime = 0;
const unsigned long sendInterval = 20;

void setup() {
  Serial.begin(9600);

  pinMode(JOY_SW, INPUT_PULLUP);
  pinMode(BUZZER, OUTPUT);
}

void loop() {
  // 讀取搖桿
  int xValue = analogRead(JOY_X);
  int yValue = analogRead(JOY_Y);

  // 按下搖桿時為 LOW
  int buttonState = (digitalRead(JOY_SW) == LOW) ? 1 : 0;

  // 傳送資料給 Processing，每 20ms 傳送一次
  if (millis() - lastSendTime >= sendInterval) {
    lastSendTime = millis();

    Serial.print(xValue);
    Serial.print(",");
    Serial.print(yValue);
    Serial.print(",");
    Serial.println(buttonState);
  }

  // 接收 Processing 的音效指令
  while (Serial.available() > 0) {
    char command = Serial.read();

    if (command == 'B') {
      // 撞到水管的音效
      tone(BUZZER, 220, 350);
    }
  }
}
