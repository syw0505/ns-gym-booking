# NS 짐 PT 예약 사이트

부산 남산동 24시간 헬스장 NS 짐의 PT 예약 사이트 (근황토크 팀 과제)

- 공개 주소: https://syw0505.github.io/ns-gym-booking/
- 회원: (트레이너) → 날짜 → 시간 → 이름·연락처 입력 후 예약 신청
- 관리자: 로그인 후 예약 승인·거절, '시간 관리'에서 요일별 PT 가능 시간 바꾸기·특정 날짜/시간 막기

## 구조
- `index.html`: 사이트 전체 (화면 + 기능). 맨 위 "설정"에서 트레이너·시간을 바꾼다
- `supabase/schema.sql`: 예약 DB. Supabase SQL Editor에서 한 번 실행
- `supabase/time_settings.sql`: 시간 관리용 표(가능 시간·막은 시간). schema.sql 다음에 한 번 실행
- `.claude/agents/`: researcher → developer → reviewer
- `.claude/skills/`: ns-booking-page(화면·기능 수정 절차), ns-deploy(배포 절차)

Supabase 키가 비어 있으면 시안 모드로 동작한다 (예약이 각자 브라우저에만 저장, 관리자 비밀번호 1234).

## 예시값 안내
트레이너는 관장님 1인(인스타 "1:1 PT 관장님 직접지도" 근거). PT 가능 시간(07~21시)은 관장님 확인 전 예시값이다. 관리자 화면 '시간 관리'에서 요일별로 저장하면 그 값이 우선하고, 저장 전에는 index.html 맨 위 설정의 TIMES를 쓴다. 트레이너가 1명이면 트레이너 선택 단계는 자동으로 숨겨진다.
