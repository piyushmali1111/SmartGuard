#include <WiFi.h>
#include <FirebaseESP32.h>
#include <MFRC522.h>
#include <ESP32Servo.h>
#include <LiquidCrystal_I2C.h>
#include <HTTPClient.h>

#define WIFI_SSID "YourWiFiName"
#define WIFI_PASSWORD "YourWiFiPassword"
#define FIREBASE_HOST "your-project.firebaseio.com"
#define FIREBASE_AUTH "your-database-secret"

// Pin definitions
#define SS_PIN 5
#define RST_PIN 4  // Changed from 22 to 4 because of I2C conflict
#define SERVO_PIN 13
#define LED_GREEN 25
#define LED_RED 26
#define BUZZER_PIN 27

FirebaseData fbdo;
FirebaseAuth auth;
FirebaseConfig config;
MFRC522 rfid(SS_PIN, RST_PIN);
Servo garageServo;
LiquidCrystal_I2C lcd(0x27, 16, 2);

// Authorized RFID UIDs (add your card UIDs here)
String authorizedCards[] = {"AB12CD34", "EF56GH78"};
int numCards = 2;

// State variables
bool presenceDetected = false;
bool safetyLockActive = false;
String garageStatus = "closed";
int doorPosition = 0; // 0=closed, 100=open

void setup() {
  Serial.begin(115200);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  while (WiFi.status() != WL_CONNECTED) delay(300);

  config.host = FIREBASE_HOST;
  config.signer.tokens.legacy_token = FIREBASE_AUTH;
  Firebase.begin(&config, &auth);
  Firebase.reconnectWiFi(true);

  SPI.begin();
  rfid.PCD_Init();
  garageServo.attach(SERVO_PIN);
  garageServo.write(0); // start closed

  lcd.init(); lcd.backlight();
  lcd.setCursor(0,0); lcd.print("SmartGuard");
  lcd.setCursor(0,1); lcd.print("Starting...");

  pinMode(LED_GREEN, OUTPUT);
  pinMode(LED_RED, OUTPUT);
  pinMode(BUZZER_PIN, OUTPUT);
  digitalWrite(LED_GREEN, HIGH); // green on = system ready
}

void openDoor() {
  garageStatus = "opening";
  Firebase.setString(fbdo, "/garage/status", "opening");
  
  for (int pos = 0; pos <= 90; pos++) {
    garageServo.write(pos);
    if (pos % 10 == 0) {
      Firebase.setInt(fbdo, "/garage/doorPosition", map(pos, 0, 90, 0, 100));
    }
    delay(15);
  }
  garageStatus = "open";
  Firebase.setString(fbdo, "/garage/status", "open");
  Firebase.setInt(fbdo, "/garage/doorPosition", 100);
}

void reverseDoor() {
  garageStatus = "open";
  Firebase.setString(fbdo, "/garage/status", "opening");
  for (int pos = garageServo.read(); pos <= 90; pos++) {
      garageServo.write(pos);
      delay(15);
  }
  garageStatus = "open";
  Firebase.setString(fbdo, "/garage/status", "open");
  Firebase.setInt(fbdo, "/garage/doorPosition", 100);
}

void activateSafetyLock() {
  Firebase.setBool(fbdo, "/garage/safetyLock", true);
  Firebase.setBool(fbdo, "/alerts/active", true);
  Firebase.setString(fbdo, "/alerts/type", "safety_lock");
  Firebase.setString(fbdo, "/alerts/message", "Human detected - door blocked");
  digitalWrite(BUZZER_PIN, HIGH); // continuous buzz
}

void closeDoor() {
  garageStatus = "closing";
  Firebase.setString(fbdo, "/garage/status", "closing");
  for (int pos = 90; pos >= 0; pos--) {
    if (presenceDetected) { reverseDoor(); activateSafetyLock(); return; }
    garageServo.write(pos);
    if (pos % 10 == 0) {
      Firebase.setInt(fbdo, "/garage/doorPosition", map(pos, 0, 90, 0, 100));
    }
    delay(15);
  }
  garageStatus = "closed";
  Firebase.setString(fbdo, "/garage/status", "closed");
  Firebase.setInt(fbdo, "/garage/doorPosition", 0);
}

void sendNotification(String title, String body) {
  HTTPClient http;
  http.begin("https://fcm.googleapis.com/fcm/send");
  http.addHeader("Authorization", "key=YOUR_FCM_SERVER_KEY");
  http.addHeader("Content-Type", "application/json");
  String payload = "{";
  payload += "\"to\":\"/topics/garage_alerts\",";
  payload += "\"notification\":{";
  payload += "\"title\":\"" + title + "\",";
  payload += "\"body\":\"" + body + "\"";
  payload += "}}";
  http.POST(payload);
  http.end();
}

void triggerIntruderAlert() {
  Firebase.setBool(fbdo, "/alerts/active", true);
  Firebase.setString(fbdo, "/alerts/type", "intrusion");
  Firebase.setString(fbdo, "/alerts/message", "Unauthorized RFID scan detected");
  digitalWrite(LED_RED, HIGH);
  digitalWrite(LED_GREEN, LOW);
  sendNotification("Security Alert", "Unknown card scanned at garage");
  for (int i = 0; i < 3; i++) {
    digitalWrite(BUZZER_PIN, HIGH); delay(200);
    digitalWrite(BUZZER_PIN, LOW); delay(200);
  }
}

void checkRFID() {
  if (!rfid.PICC_IsNewCardPresent() || !rfid.PICC_ReadCardSerial()) return;
  String uid = "";
  for (byte i = 0; i < rfid.uid.size; i++) {
    uid += String(rfid.uid.uidByte[i], HEX);
  }
  uid.toUpperCase();
  bool authorized = false;
  for (int i = 0; i < numCards; i++) {
    if (uid == authorizedCards[i]) { authorized = true; break; }
  }
  if (authorized) {
    if (garageStatus == "closed") openDoor();
    else closeDoor();
    Firebase.setString(fbdo, "/logs/" + String(millis()), 
      "{event:RFID_SCAN,method:RFID,details:Authorized card " + uid + "}");
  } else {
    triggerIntruderAlert();
    Firebase.setString(fbdo, "/logs/" + String(millis()),
      "{event:UNAUTHORIZED_RFID,method:RFID,details:Unknown card " + uid + "}");
  }
  rfid.PICC_HaltA();
}

void updateDisplay() {
  lcd.clear();
  lcd.setCursor(0,0);
  lcd.print(garageStatus == "open" ? "OPEN" : "CLOSED");
  lcd.setCursor(0,1);
  lcd.print(presenceDetected ? "HUMAN DETECTED" : "CLEAR");
}

void loop() {
  Firebase.getBool(fbdo, "/garage/presence", &presenceDetected);
  Firebase.getBool(fbdo, "/garage/safetyLock", &safetyLockActive);

  // Multi-Node Validation for Presence (Consensus rule)
  int activeNodes = 0;
  float var1, var2, var3;
  Firebase.getFloat(fbdo, "/rssi/node1/variance", &var1);
  Firebase.getFloat(fbdo, "/rssi/node2/variance", &var2);
  Firebase.getFloat(fbdo, "/rssi/node3/variance", &var3);
  
  if (var1 > 5.0) activeNodes++;
  if (var2 > 5.0) activeNodes++;
  if (var3 > 5.0) activeNodes++;
  bool confirmedPresence = (activeNodes >= 2);
  
  if (confirmedPresence != presenceDetected) {
     Firebase.setBool(fbdo, "/garage/presence", confirmedPresence);
     presenceDetected = confirmedPresence;
     if (!confirmedPresence) {
       Firebase.setBool(fbdo, "/garage/safetyLock", false);
       Firebase.setBool(fbdo, "/alerts/active", false);
       Firebase.setString(fbdo, "/alerts/type", "none");
     }
  }

  String command = "";
  Firebase.getString(fbdo, "/garage/command", &command);

  if (command == "open" && !presenceDetected) {
    sendNotification("Garage Opened", "Your garage was opened via app");
    openDoor();
    Firebase.setString(fbdo, "/garage/command", "none");
  }
  if (command == "close" && !presenceDetected && !safetyLockActive) {
    closeDoor();
    Firebase.setString(fbdo, "/garage/command", "none");
  }

  checkRFID();
  updateDisplay();
  Firebase.setTimestamp(fbdo, "/garage/lastUpdated");

  delay(500);
}
