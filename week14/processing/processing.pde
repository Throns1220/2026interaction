
import processing.serial.*;

// ========================================
// 像素鳥 Flappy Bird
// Maker UNO + Joystick + Processing
// ========================================

Serial myPort;

// 遊戲畫面
final int W = 800;
final int H = 600;

// 遊戲狀態
final int START = 0;
final int PLAYING = 1;
final int GAMEOVER = 2;

int gameState = START;

// 小鳥
float birdX = 180;
float birdY = 300;
float birdVelocity = 0;

final float GRAVITY = 0.42;
final float JUMP_POWER = -8.5;
final int BIRD_SIZE = 28;

// 水管
ArrayList<Pipe> pipes = new ArrayList<Pipe>();

final int PIPE_WIDTH = 85;
final int PIPE_GAP = 175;

float pipeSpeed = 3.2;
int pipeInterval = 95;
int frameCounter = 0;

// 分數
int score = 0;

// 搖桿資料
int joyX = 512;
int joyY = 512;
int joyButton = 0;

int centerX = 512;
int centerY = 512;

int deadZone = 150;

boolean joystickWasMoved = false;
boolean buttonWasPressed = false;

boolean serialConnected = false;

// 背景顏色
color skyColor = color(110, 195, 240);


// ========================================
// 初始化
// ========================================

void setup() {
  size(800, 600);

  pixelDensity(1);
  frameRate(60);

  textFont(createFont("Arial", 24));
  noSmooth();

  println("可用的序列埠：");
  println(Serial.list());


// 建立 COM4 連線

try {

  myPort = new Serial(this, "COM4", 9600);

  // 清除舊資料
  myPort.clear();

  // 不使用 bufferUntil，改由 draw() 主動讀取
  serialConnected = true;

  println("COM4 連線成功！");

} catch (Exception e) {

  serialConnected = false;

  println("COM4 連線失敗！");
  println(e.getMessage());
}

  resetGame();
}


void readJoystick() {

  if (!serialConnected) return;

  while (myPort.available() > 0) {

    String data = myPort.readStringUntil('\n');

    if (data == null) continue;

    data = trim(data);

    // 忽略啟動訊息
    if (data.equals("READY")) {
      println("Arduino 已準備完成！");
      continue;
    }

    String[] values = split(data, ',');

    if (values.length != 3) {
      println("資料格式不符：" + data);
      continue;
    }

    try {

      int newX = int(trim(values[0]));
      int newY = int(trim(values[1]));
      int newSW = int(trim(values[2]));

      if (newX >= 0 && newX <= 1023 &&
          newY >= 0 && newY <= 1023 &&
          (newSW == 0 || newSW == 1)) {

        joyX = newX;
        joyY = newY;
        joyButton = newSW;
      }

    } catch (Exception e) {

      println("資料解析錯誤：" + data);
    }
  }
}

// ========================================
// 讀取 Arduino 傳來的資料
// ========================================

void serialEvent(Serial port) {

  String data = port.readStringUntil('\n');

  if (data == null) return;

  data = trim(data);

  String[] values = split(data, ',');

  if (values.length == 3) {
    try {
      joyX = int(values[0]);
      joyY = int(values[1]);
      joyButton = int(values[2]);

    } catch (Exception e) {
      println("搖桿資料格式錯誤");
    }
  }
}


// ========================================
// 判斷搖桿是否被推動
// ========================================

boolean joystickMoved() {

  boolean movedX = abs(joyX - centerX) > deadZone;
  boolean movedY = abs(joyY - centerY) > deadZone;

  return movedX || movedY;
}


// ========================================
// 主程式
// ========================================

void draw() {

  background(skyColor);

  drawBackground();

  // 檢查搖桿
  boolean moved = joystickMoved();

  boolean newMovement = moved && !joystickWasMoved;

  boolean newButtonPress =
    (joyButton == 1 && !buttonWasPressed);

  joystickWasMoved = moved;
  buttonWasPressed = (joyButton == 1);


  // 開始畫面
  if (gameState == START) {

    drawBird();
    drawStartScreen();

    if (newMovement) {
      gameState = PLAYING;
      birdVelocity = JUMP_POWER;
    }
  }


  // 遊戲中
  else if (gameState == PLAYING) {

    // 推動搖桿任何方向都能跳
    if (newMovement) {
      birdVelocity = JUMP_POWER;
    }

    updateBird();
    updatePipes();

    drawPipes();
    drawBird();
    drawScore();

    checkCollision();
  }


  // 遊戲結束
  else if (gameState == GAMEOVER) {

    drawPipes();
    drawBird();
    drawScore();
    drawGameOver();

    // 按下搖桿按鈕重新開始
    if (newButtonPress) {
      resetGame();
      gameState = START;
    }
  }
}


// ========================================
// 更新小鳥
// ========================================

void updateBird() {

  birdVelocity += GRAVITY;
  birdY += birdVelocity;

}


// ========================================
// 繪製小鳥
// ========================================

void drawBird() {

  pushMatrix();

  translate(birdX, birdY);

  // 身體
  noStroke();
  fill(255, 220, 30);
  rect(-14, -10, 28, 22);

  // 頭部
  fill(255, 230, 45);
  rect(-8, -15, 18, 10);

  // 翅膀
  fill(245, 165, 20);
  rect(-12, 0, 14, 9);

  // 眼睛
  fill(255);
  rect(3, -10, 8, 8);

  fill(0);
  rect(7, -8, 3, 4);

  // 嘴巴
  fill(255, 120, 20);
  rect(12, -2, 10, 6);

  popMatrix();
}


// ========================================
// 建立水管
// ========================================

class Pipe {

  float x;
  float topHeight;

  boolean passed = false;

  Pipe(float startX) {

    x = startX;

    topHeight = random(100, H - PIPE_GAP - 100);
  }

  void update() {
    x -= pipeSpeed;
  }

  void display() {

    noStroke();

    // 上方水管
    fill(30, 170, 60);
    rect(x, 0, PIPE_WIDTH, topHeight);

    // 上方水管邊框
    fill(20, 125, 45);
    rect(x - 5, topHeight - 22,
         PIPE_WIDTH + 10, 22);

    // 下方水管
    float bottomY = topHeight + PIPE_GAP;

    fill(30, 170, 60);
    rect(x, bottomY,
         PIPE_WIDTH, H - bottomY);

    // 下方水管邊框
    fill(20, 125, 45);
    rect(x - 5, bottomY,
         PIPE_WIDTH + 10, 22);

    // 高光
    fill(100, 220, 100);
    rect(x + 12, 0, 8, topHeight - 22);
    rect(x + 12, bottomY + 22,
         8, H - bottomY - 22);
  }

  boolean collides() {

    float birdLeft = birdX - 12;
    float birdRight = birdX + 12;

    float birdTop = birdY - 12;
    float birdBottom = birdY + 12;

    boolean horizontal =
      birdRight > x && birdLeft < x + PIPE_WIDTH;

    boolean hitTop =
      birdTop < topHeight;

    boolean hitBottom =
      birdBottom > topHeight + PIPE_GAP;

    return horizontal && (hitTop || hitBottom);
  }
}


// ========================================
// 更新水管
// ========================================

void updatePipes() {

  frameCounter++;

  if (frameCounter >= pipeInterval) {

    pipes.add(new Pipe(W + 20));

    frameCounter = 0;
  }

  for (int i = pipes.size() - 1; i >= 0; i--) {

    Pipe p = pipes.get(i);

    p.update();

    // 通過一整對水管才加分
    if (!p.passed && p.x + PIPE_WIDTH < birdX) {

      p.passed = true;
      score++;
    }

    // 移除畫面外的水管
    if (p.x + PIPE_WIDTH < 0) {
      pipes.remove(i);
    }
  }
}


// ========================================
// 繪製水管
// ========================================

void drawPipes() {

  for (Pipe p : pipes) {
    p.display();
  }
}


// ========================================
// 碰撞判斷
// ========================================

void checkCollision() {

  boolean hit = false;

  // 撞到地面或天花板
  if (birdY - 14 < 0 || birdY + 14 > H) {
    hit = true;
  }

  // 撞到水管
  for (Pipe p : pipes) {

    if (p.collides()) {
      hit = true;
      break;
    }
  }

  if (hit) {

    gameState = GAMEOVER;

    // 通知 Arduino 播放音效
    if (serialConnected) {
      myPort.write('B');
    }
  }
}


// ========================================
// 分數
// ========================================

void drawScore() {

  fill(255);
  textSize(32);
  textAlign(LEFT, TOP);

  text("SCORE: " + score, 20, 20);
}


// ========================================
// 開始畫面
// ========================================

void drawStartScreen() {

  fill(255);
  textAlign(CENTER, CENTER);

  textSize(48);
  text("PIXEL BIRD", W / 2, 170);

  textSize(23);
  text("Push the joystick to START!",
       W / 2, 240);

  textSize(18);
  text("Push ANY direction to fly UP",
       W / 2, 285);

  drawGround();
}


// ========================================
// 結束畫面
// ========================================

void drawGameOver() {

  fill(0, 0, 0, 150);
  rect(0, 0, W, H);

  fill(255, 80, 60);
  textAlign(CENTER, CENTER);

  textSize(52);
  text("GAME OVER", W / 2, 210);

  fill(255);

  textSize(30);
  text("SCORE: " + score, W / 2, 285);

  textSize(21);
  text("Press joystick button to restart",
       W / 2, 355);
}


// ========================================
// 背景
// ========================================

void drawBackground() {

  noStroke();

  // 雲朵
  fill(255, 255, 255, 180);

  rect(100, 100, 65, 20);
  rect(120, 85, 35, 25);

  rect(500, 150, 75, 20);
  rect(525, 135, 35, 25);

  // 地面
  drawGround();
}


void drawGround() {

  noStroke();

  fill(90, 190, 70);
  rect(0, H - 25, W, 25);

  fill(160, 110, 55);
  rect(0, H - 12, W, 12);
}


// ========================================
// 重置遊戲
// ========================================

void resetGame() {

  birdY = 300;
  birdVelocity = 0;

  score = 0;

  pipes.clear();

  frameCounter = 0;

  joystickWasMoved = joystickMoved();
  buttonWasPressed = (joyButton == 1);

}
