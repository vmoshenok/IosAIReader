# iPad AI Reader

## Overview
SwiftUI iPad application (iPadOS 18.0+) - AI-powered PDF reader with integrated translation, word memory tracking, and quiz-based vocabulary training.

## Architecture
- **Framework**: SwiftUI + PDFKit (UIViewRepresentable)
- **Persistence**: SwiftData
- **Translation API**: Groq (OpenAI-compatible, free tier)
- **Build**: GitHub Actions (macOS runners)
- **Distribution**: AltStore sideloading

## Project Structure
```
iPadReader/
├── iPadReaderApp.swift          # Entry point + SwiftData container
├── Models/
│   ├── SavedWord.swift          # Word persistence model
│   └── AppSettings.swift        # App configuration model
├── Views/
│   ├── MainTabView.swift        # Tab navigation
│   ├── Library/LibraryView.swift
│   ├── Reader/
│   │   ├── PDFReaderView.swift
│   │   ├── TranslationOverlay.swift
│   │   └── SentenceExtractor.swift
│   ├── Words/WordListView.swift
│   ├── Quiz/
│   │   ├── QuizView.swift
│   │   └── QuizGenerator.swift
│   └── Settings/SettingsView.swift
├── Services/
│   ├── GroqService.swift
│   └── TranslationService.swift
└── Assets.xcassets/
```

## Key Dependencies
- No external packages - pure Apple frameworks + URLSession
- PDFKit for PDF rendering
- SwiftData for persistence
- URLSession for Groq API calls

## Build Commands
```bash
# Local build (requires macOS + Xcode)
xcodebuild -project iPadReader.xcodeproj -scheme iPadReader -sdk iphoneos -configuration Release archive -archivePath build/iPadReader.xcarchive

# Cloud build via GitHub Actions - push to trigger
git push origin main
```

## API Configuration
- Groq endpoint: https://api.groq.com/openai/v1/chat/completions
- Default model: llama-3.3-70b-versatile
- Free tier: 14,400 requests/day
- User enters their own API key in Settings

## Testing
- Build verification via xcodebuild
- PDF rendering: open any PDF, verify text selection works
- Translation: select word, verify Groq API response
- Word saving: verify SwiftData persistence and counter increment
- Quiz: verify generation from saved words
