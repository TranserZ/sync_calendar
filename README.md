# Sync Schedule

개인 일정을 관리하면서, 일정의 **내용은 공개하지 않고** 가능한 시간대만 공유할 수 있는 Flutter 앱입니다.

## 주요 기능

### 캘린더
- 커스텀 월간 캘린더 (최대 3개 이벤트 레인, 멀티데이 이벤트 바 표시)
- 좌우 스와이프 또는 버튼으로 월 이동
- 오늘: 열 전체 파란색 음영 표시
- 선택된 날: 열 전체 회색 음영 표시
- 한국 공휴일 자동 표시 (Nager.Date API)
- 일요일/공휴일 빨강, 토요일 파랑으로 구분

### 일정 관리
- 일정 추가 / 수정 / 삭제
- 종일 일정 지원
- 카테고리 및 색상 지정
- 반복 옵션: 매일 / 매주 / 평일(월~금) / 매월(날짜) / 매월(N번째 요일) / 매년

### 공유방 (프라이버시 보호)
- 방 생성 후 초대 코드로 멤버 참여
- 개인 일정은 **가능/불가능 여부(boolean)만** 서버에 업로드 → 일정 내용 비공개
- 멤버별 가능 시간 히트맵 시각화
- 가장 많이 겹치는 Best 시간 구간 자동 추천 (연속 슬롯 병합)

## 기술 스택

| 항목 | 내용 |
|------|------|
| Framework | Flutter 3.32 / Dart 3.8 |
| 상태관리 | Riverpod 3.x (NotifierProvider) |
| 인증 | Firebase Auth + Google Sign-In |
| DB | Cloud Firestore (원격) + Hive (로컬 캐시) |
| 공휴일 | [Nager.Date API](https://date.nager.at) |
| 빌드 | AGP 8.x / Kotlin 2.x / Java 17 |

## 프로젝트 구조

```
lib/
├── core/
│   ├── constants/       # 앱 상수
│   ├── theme/           # AppTheme
│   └── utils/           # 날짜 유틸 (AppDateUtils)
├── data/
│   ├── models/          # EventModel, CategoryModel, RoomModel
│   └── repositories/    # Firestore + Hive CRUD
├── features/
│   ├── auth/            # 로그인 (Google)
│   ├── calendar/
│   │   ├── presentation/
│   │   │   ├── providers/   # Riverpod providers
│   │   │   ├── screens/     # CalendarScreen, EventEditScreen
│   │   │   └── widgets/     # CustomMonthCalendar
│   │   └── utils/
│   │       └── recurrence.dart  # 반복 일정 확장 로직
│   └── room/
│       ├── presentation/
│       │   ├── providers/   # roomResultProvider (클라이언트 집계)
│       │   ├── screens/     # RoomList, RoomDetail, Create, Join
│       │   └── widgets/     # AvailabilityHeatmap
│       └── ...
└── main.dart
```

## 시작하기

### 사전 준비
- Flutter SDK 3.32+
- Firebase 프로젝트 및 `google-services.json` (android/app/)
- Google Sign-In SHA-1 등록

### 실행

```bash
flutter pub get
flutter run
```

## 프라이버시 설계

공유방에 참여하면 앱이 내 Firestore 일정을 읽어 슬롯별 `true/false` 배열로 변환한 뒤 업로드합니다. 서버에는 가능 여부만 저장되며 일정 제목·내용은 전송되지 않습니다.

```
내 일정 (로컬)  →  [true, false, true, true, ...]  →  Firestore
                        ↑ 가능/불가능만 공유
```
