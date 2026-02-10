## bash_scripts

Rocky Linux / RHEL 계열 서버를 위한 자동화 Bash 스크립트 모음 레포지토리입니다.  
서버 초기 세팅, 파이썬 빌드 설치, Chrome & ChromeDriver 환경 구성 등을 자동으로 수행합니다.

### 특징
- **서버 초기 세팅 자동화**: 스왑/ZRAM 설정, 기본 패키지 설치 등을 한 번에 처리합니다.
- **파이썬 소스 빌드 설치**: 지정한 버전의 파이썬을 직접 빌드하여 `/usr/local` 에 설치합니다.
- **크롬 / 크롬드라이버 / Xvfb 설치**: GUI 없는 서버에서도 브라우저 자동화를 사용할 수 있도록 환경을 구성합니다.
- **텔레그램 알림 지원**: 작업 완료 여부를 텔레그램 메시지로 알려줍니다.

### 요구 사항
- **운영체제**
  - RHEL 계열 Linux (예: Rocky Linux, CentOS Stream, AlmaLinux 등)
  - `dnf` 또는 `yum` 패키지 매니저 사용 환경
- **권한**
  - 두 스크립트 모두 **root 권한**으로 실행해야 합니다. (예: `sudo -i` 후 실행 또는 `sudo bash ...`)
- **네트워크**
  - 패키지 설치 및 파일 다운로드를 위한 인터넷 연결
- **텔레그램 설정 (선택)**
  - `auto_script.sh`, `auto_install_chromedriver.sh` 상단의 `TG_ALARM_TOKEN`, `CHAT_ID` 값을 자신의 봇/채팅방 정보로 수정하면,
    작업 완료 시 텔레그램 메시지를 받을 수 있습니다.

> **보안 주의:** 실제 운영 환경에서는 토큰/챗ID를 레포지토리에 그대로 올리지 말고,  
> 개인 환경에서만 수정하여 사용하거나 별도 환경변수/설정 파일로 관리하는 것을 권장합니다.

### 설치 및 준비
```bash
# 레포지토리 클론
git clone https://github.com/USERNAME/bash_scripts.git
cd bash_scripts

# 실행 권한 부여 (필요 시)
chmod +x *.sh
```

### 사용 방법 개요
각 스크립트는 다음과 같이 실행할 수 있습니다.

```bash
sudo ./auto_script.sh
# 또는
sudo bash auto_script.sh
```

스크립트별 상세 사용 방법은 아래를 참고하세요.

---

### auto_script.sh
Rocky/RHEL 계열 서버에서 **특정 파이썬 버전을 소스 빌드로 설치**하고,  
메모리 스왑/ZRAM, 기본 도구 설치 등을 자동으로 수행하는 스크립트입니다.

#### 주요 기능
- 사용자 입력으로 **파이썬 버전**(예: `3.10.11`)을 받아 유효성 검사 후 빌드
- `/swapfile` 기반 스왑 공간 설정 및 ZRAM 구성 (`zram-generator` 사용)
- 시스템 패키지 업데이트 (`yum update -y`)
- 파이썬 빌드에 필요한 필수 패키지 설치
  - `gcc`, `openssl-devel`, `bzip2-devel`, `libffi-devel`, `zlib-devel`, `wget`, `make`, `sqlite-devel` 등
- `/usr/src` 에서 Python 소스를 다운로드/빌드 후 `make altinstall` 수행
- `/usr/local/bin` 에 `python`, `python3`, `pip`, `pip3` 심볼릭 링크 생성  
  (입력한 버전의 메이저/마이너 버전 예: `3.10` 기준)
- `lrzsz`, `nano`, `tmux` 등 유틸리티 설치
- `/var/log/auto_script.log` 에 상세 로그 기록
- 작업 완료 후 텔레그램 알림 전송 (옵션)

#### 실행 예시
```bash
sudo chmod +x auto_script.sh
sudo ./auto_script.sh

# 실행 후 프롬프트 예시
# 설치하실 파이썬 버전을 입력하세요(3.10.11) : 3.10.11
# 사용자 이름을 입력하세요(rocky) : rocky
```

#### 로그 위치
- 실행 로그: `/var/log/auto_script.log`

---

### auto_install_chromedriver.sh
서버 환경에서 **Google Chrome + ChromeDriver + Xvfb** 를 설치하고,  
브라우저 자동화를 위한 기본 환경을 구성하는 스크립트입니다.

#### 주요 기능
- Google Chrome 공식 리포지토리 등록 (`/etc/yum.repos.d/google-chrome.repo`)
- `google-chrome-stable` 설치 및 버전 확인
- `unzip` 설치
- 지정된 버전의 `chromedriver-linux64.zip` 다운로드  
  - 현재 스크립트 기준: `134.0.6998.165` 버전 경로 사용
- `chromedriver` 를 `/usr/local/bin/` 에 배치 및 실행 권한 부여
- 시스템 타임존을 `Asia/Seoul` 로 변경
- `Xvfb` 설치 및 백그라운드 실행 (`DISPLAY=:99` 설정)
- `chromedriver --version` 확인
- 작업 완료 후 텔레그램 알림 전송 (옵션)

#### 실행 예시
```bash
sudo chmod +x auto_install_chromedriver.sh
sudo ./auto_install_chromedriver.sh
```

> 설치가 끝나면 서버를 한 번 **재부팅**하는 것을 권장합니다.

---

### 개발 / 기여 가이드
- **코딩 스타일**
  - 가능한 한 에러를 조기에 감지할 수 있도록 방어적으로 작성합니다.
  - 공통적으로 사용할 수 있는 함수(로그/명령 실행 등)는 재사용을 고려합니다.
- **커밋 메시지**
  - 한글 또는 영어 모두 허용하되, 변경 의도가 드러나도록 작성합니다.

버그 제보, 기능 제안, 문서 개선 등 어떤 형태의 기여도 환영합니다.

### 라이선스
이 레포지토리의 라이선스 정보는 필요에 따라 여기에 추가하거나, 별도의 `LICENSE` 파일로 관리하세요.
