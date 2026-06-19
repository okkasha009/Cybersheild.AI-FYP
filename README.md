# CyberShield AI

CyberShield AI is an AI-powered cybersecurity platform designed to protect users from modern digital threats such as deepfake images, scam SMS messages, and fraudulent phone calls.

This project combines deep learning, natural language processing, backend API integration, and mobile application development into one complete security system.

CyberShield AI was developed as a Final Year Project to help normal users quickly identify suspicious digital content and stay safe from online fraud.

## Project Overview

In today's digital world, cyber threats are increasing rapidly. Fake AI-generated images, scam messages, and fraud calls are becoming more difficult to detect manually.

CyberShield AI solves this problem by providing a simple and user-friendly mobile application that can detect:

- Deepfake and AI-generated images
- Scam SMS messages
- Fraudulent call transcripts
- Suspicious text patterns
- Social engineering content
- Fake offers and OTP scams

The system uses AI models to analyze user input and provide detection results in an easy and understandable way.

## Main Modules

CyberShield AI contains three main detection modules:

### 1. Deepfake Image Detection

This module detects whether an uploaded image is real or AI-generated.

It uses a Swin Transformer-based model trained on real and fake image datasets. The model analyzes image patterns, fake textures, unnatural details, and visual artifacts commonly found in AI-generated images.

### 2. SMS Scam Detection

This module detects whether an SMS message is safe or scam-related.

The model analyzes the message text and identifies scam patterns such as OTP fraud, fake rewards, banking scams, phishing attempts, threatening messages, and suspicious links.

### 3. Fraudulent Call Detection

This module analyzes call transcripts and detects whether the caller's content is suspicious or scam-related.

It can identify fraud-style language, fake urgency, banking fraud, social engineering, and other suspicious communication patterns used in scam calls.

## AI Models Used

CyberShield AI uses two main AI models:

### Swin Transformer Model

The Swin Transformer model is used for deepfake and AI-generated image detection.

It was trained using real and fake image datasets. The training process included image preprocessing, dataset splitting, model fine-tuning, validation, and saving the trained model for backend integration.

### DistilBERT / NLP-Based Model

The SMS and Call detection model is based on natural language processing.

It was trained on scam and legitimate text data to classify messages and call transcripts as safe or suspicious. The model focuses on fraud patterns, suspicious intent, scam keywords, and real-world social engineering language.

## Key Features

- Detects AI-generated and deepfake images
- Detects scam SMS messages
- Detects fraudulent call transcripts
- Uses Swin Transformer for image detection
- Uses NLP model for SMS and call analysis
- Mobile application interface
- Backend API integration
- User authentication
- Fast and accurate detection results
- User-friendly design for non-technical users
- Suitable for cybersecurity and fraud prevention use cases

## Why CyberShield AI Is Useful

Most online detection tools focus on only one type of threat, such as spam messages or AI-generated images. CyberShield AI combines multiple cyber threat detection modules into one platform.

It is useful because it can help users detect threats before they become victims of fraud.

CyberShield AI is designed to be practical, simple, and easy to use. The system is not only a machine learning model; it is a complete AI-based cybersecurity application.

## Model Training Process

### Image Model Training

The image detection model was trained using the following steps:

1. Collected real and AI-generated image datasets
2. Cleaned and organized the dataset
3. Split the data into training and validation sets
4. Applied image preprocessing such as resizing and normalization
5. Loaded the Swin Transformer model
6. Fine-tuned the model for binary classification
7. Trained the model to classify images as real or fake
8. Evaluated the model using validation accuracy
9. Saved the trained model for backend API use

### SMS and Call Model Training

The SMS and call detection model was trained using the following steps:

1. Collected scam and legitimate text datasets
2. Cleaned and prepared text data
3. Removed unnecessary noise from text
4. Tokenized the text data
5. Trained an NLP-based classification model
6. Evaluated the model using accuracy, precision, recall, and F1-score
7. Tested the model on scam SMS and call transcript examples
8. Saved the trained model for prediction and API integration

## How It Works

The user interacts with the CyberShield AI mobile application.

For image detection:

1. User uploads an image
2. Image is sent to the backend API
3. Swin Transformer model analyzes the image
4. System returns whether the image is real or AI-generated

For SMS detection:

1. User enters or uploads an SMS message
2. Text is sent to the backend API
3. NLP model analyzes the message
4. System returns whether the SMS is safe or scam-related

For call detection:

1. Call content or transcript is analyzed
2. NLP model checks suspicious patterns
3. System identifies whether the call content is safe or fraudulent

## Technologies Used

- Python
- Machine Learning
- Deep Learning
- Natural Language Processing
- Swin Transformer
- DistilBERT / Transformer-based NLP
- PyTorch
- Scikit-learn
- Pandas
- NumPy
- Flutter
- Firebase Authentication
- Backend API
- Mobile Application Development

## Use Cases

CyberShield AI can be used in:

- Scam SMS detection
- Fraud call detection
- Deepfake image detection
- Mobile security applications
- Cybersecurity awareness tools
- Fake profile image detection
- Fraud prevention systems
- Digital safety platforms
- AI-powered threat detection systems

## Project Results

CyberShield AI successfully detects deepfake images, scam SMS messages, and fraudulent call transcripts.

In testing, the SMS and Call detection model produced strong and reliable results because it was trained specifically on scam-style text and fraud communication patterns.

The deepfake image detection model also showed strong performance by identifying AI-generated image artifacts, fake textures, and unnatural visual patterns.

## Future Improvements

Future improvements for CyberShield AI include:

- Add more real-world scam datasets
- Improve multilingual scam detection
- Add phishing website detection
- Add real-time live audio call scanning
- Add video deepfake detection
- Improve mobile app UI and reporting system
- Deploy the system on a scalable cloud server
- Add continuous learning for new cyber threat patterns

## Project Structure

```text
CyberShield-AI/
│
├── AI_Image_Distinguish_Model/
│   ├── trained image model
│   ├── image preprocessing code
│   └── prediction scripts
│
├── SMS_CALL_Model/
│   ├── trained NLP model
│   ├── dataset processing code
│   └── prediction scripts
│
├── Backend_API/
│   ├── API routes
│   ├── model integration
│   └── prediction endpoints
│
├── Mobile_App/
│   ├── Flutter application
│   ├── authentication screens
│   └── detection screens
│
└── README.md

## How to Run the Project

Follow these steps to run **CyberShield AI** on your local system.

## Prerequisites

Before running the project, make sure these tools are installed:

* Flutter SDK
* Dart SDK
* Android Studio
* VS Code
* Git
* Python
* Firebase configuration files

Check Flutter installation:

```bash
flutter --version
```

Check Flutter environment:

```bash
flutter doctor
```

If there are any issues in `flutter doctor`, fix them before running the project.

## Clone the Repository

Clone the project from GitHub:

```bash
git clone https://github.com/okkasha009/Cybersheild.AI-FYP.git
```

Go to the project folder:

```bash
cd Cybersheild.AI-FYP
```

## Install Flutter Dependencies

Run this command to install all Flutter packages:

```bash
flutter pub get
```

## Firebase Setup

This project uses Firebase for authentication and backend-related services.

Make sure the Firebase configuration files are available:

For Android:

```text
android/app/google-services.json
```

For iOS:

```text
ios/Runner/GoogleService-Info.plist
```

If Firebase files are missing, configure Firebase again using:

```bash
flutterfire configure
```

Then run:

```bash
flutter pub get
```

## Run the Flutter App

To check available devices:

```bash
flutter devices
```

To run the app on a connected Android device or emulator:

```bash
flutter run
```

To run on Chrome browser:

```bash
flutter run -d chrome
```

To run on Windows desktop:

```bash
flutter run -d windows
```

## Build the App

To build Android APK:

```bash
flutter build apk --release
```

To build Android App Bundle:

```bash
flutter build appbundle --release
```

To build Web version:

```bash
flutter build web
```

## Run Backend API

If the backend API folder is included in the project, go to the backend folder:

```bash
cd Backend_API
```

Create a Python virtual environment:

```bash
python -m venv .venv
```

Activate virtual environment on Windows:

```bash
.venv\Scripts\activate
```

Install backend dependencies:

```bash
pip install -r requirements.txt
```

Run the backend server:

```bash
python app.py
```

If the backend uses FastAPI, run:

```bash
uvicorn main:app --reload
```

The backend will usually run on:

```text
http://127.0.0.1:8000
```

## Run AI Image Detection Model

Go to the image model folder:

```bash
cd AI_Image_Distinguish_Model
```

Install required packages:

```bash
pip install -r requirements.txt
```

Run prediction script:

```bash
python predict.py
```

## Run SMS and Call Detection Model

Go to the SMS and Call model folder:

```bash
cd SMS_CALL_Model
```

Install required packages:

```bash
pip install -r requirements.txt
```

Run the main file:

```bash
python main.py
```

## Common Flutter Commands

Clean the project:

```bash
flutter clean
```

Reinstall packages:

```bash
flutter pub get
```

Run project again:

```bash
flutter run
```

Upgrade Flutter packages:

```bash
flutter pub upgrade
```

Analyze project errors:

```bash
flutter analyze
```

Run tests:

```bash
flutter test
```

## Common Git Commands

Check current Git status:

```bash
git status
```

Add all files:

```bash
git add .
```

Commit changes:

```bash
git commit -m "Update CyberShield AI project"
```

Push changes to GitHub:

```bash
git push origin main
```

If this is the first push:

```bash
git push -u origin main
```

## Troubleshooting

If packages are not loading correctly, run:

```bash
flutter clean
flutter pub get
flutter run
```

If Android build fails, run:

```bash
flutter doctor
```

If Gradle issue appears, try:

```bash
cd android
gradlew clean
cd ..
flutter pub get
flutter run
```

If Firebase error appears, check that `google-services.json` exists inside:

```text
android/app/
```

If Python model packages are missing, install them again:

```bash
pip install -r requirements.txt
```

## Final Note

CyberShield AI can be run as a Flutter mobile application with AI model support through backend APIs. The Flutter app provides the user interface, while the AI models handle deepfake image detection, scam SMS detection, and fraudulent call transcript analysis.
