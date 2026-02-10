#!/bin/bash

# init setting
TG_ALARM_TOKEN=
CHAT_ID=


# color
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 스크립트 실행 시 루트 권한 확인
if [ "$EUID" -ne 0 ]; then 
    echo -e "이 스크립트는 ${RED}root${NC} 권한으로 실행해야 합니다."
    exit 1
fi

# 로그 파일 설정
LOG_FILE="/var/log/auto_script.log"
exec 1> >(tee -a "$LOG_FILE")
exec 2>&1

# 날짜 시간 로깅 함수
log_message() {
    echo -e "[$(date '+%Y-%m-%d %H:%M:%S')] $1"
}

# 명령어 실행 함수
execute_command() {
    local command="$1"
    log_message "실행 명령어: ${YELLOW}$command${NC}"
    eval "$command"
    
    if [ $? -eq 0 ]; then
        log_message "${GREEN}명령어 실행 성공${NC}"
    else
        log_message "${RED}명령어 실행 실패${NC}"
    fi
}

# 환경변수 설정 함수
set_environment_variable() {
    local var_name="$1"
    local var_value="$2"
    local profile_file="$3"
    
    # 기존 변수가 있는지 확인
    if grep -q "^export ${var_name}=" "$profile_file"; then
        # 기존 변수 업데이트
        sed -i "s|^export ${var_name}=.*|export ${var_name}=${var_value}|g" "$profile_file"
        log_message "환경변수 ${var_name} 업데이트됨"
    else
        # 새 변수 추가
        echo "export ${var_name}=${var_value}" >> "$profile_file"
        log_message "새 환경변수 ${var_name} 추가됨"
    fi
}

# 환경변수 제거 함수
remove_environment_variable() {
    local var_name="$1"
    local profile_file="$2"
    
    if grep -q "^export ${var_name}=" "$profile_file"; then
        sed -i "/^export ${var_name}=/d" "$profile_file"
        log_message "환경변수 ${var_name} 제거됨"
    else
        log_message "환경변수 ${var_name}가 존재하지 않음"
    fi
}


#########################################################################
# START SCRIPT
#########################################################################
read -p "설치하실 파이썬 버전을 입력하세요(3.10.11) : " PYTHON_VER

if ! [[ $PYTHON_VER =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo -e "${RED}에러: 올바르지 않은 버전 형식입니다${NC}: $PYTHON_VER"
    exit 1  # 오류와 함께 스크립트 종료
fi
# 여기서부터는 버전 형식이 올바른 경우의 코드가 실행됨
log_message "${GREEN}버전 형식이 올바릅니다${NC}: $PYTHON_VER"

MAIN_PYTHON_VER=${PYTHON_VER:0:4}
log_message "main version info: $MAIN_PYTHON_VER"
log_message "full version info: $PYTHON_VER"

read -p "사용자 이름을 입력하세요(rocky) : " USERNAME
# USERNAME=$(whoami)
if [ -z "$USERNAME" ]; then
    log_message "${RED}사용자 이름이 비어있습니다${NC}"
    exit 1
fi


log_message "사용자이름: $USERNAME"


CPU_COUNT=$(nproc)
# BEST_MAKE_CPU_COUNT=$(( $(nproc) * 12 / 10 ))

TOTAL_MEMORY=$(free -m | awk '/^Mem:/{print $2}')
# 메모리 양에 따라 병렬 작업 수 결정
if [ "$TOTAL_MEMORY" -lt 512 ]; then  # 0.5GB 미만
    JOBS=1
elif [ "$TOTAL_MEMORY" -lt 1024 ]; then  # 0.5GB ~ 1GB
    JOBS=2
elif [ "$TOTAL_MEMORY" -lt 2048 ]; then  # 1GB ~ 2GB
    JOBS=4
else  # 2GB 이상
    JOBS=$(nproc)  # CPU 코어 수만큼 병렬 작업 설정
fi

GLOBAL_ENV_FILE="/etc/profile"

execute_command "cat /etc/redhat-release"
log_message "시스템의 총 CPU 코어 수: $CPU_COUNT"
log_message "Detected memory: ${TOTAL_MEMORY}MB, will using make -j ${JOBS}"

#echo "최적화된 MAKE -j 매개변수: $BEST_MAKE_CPU_COUNT"

# 예제 자동화 작업
log_message "${GREEN}자동화 스크립트 시작${NC}"

# 메모리 스왑공간 추가
# log_message "2GB 메모리 스왑공간 추가"
# execute_command "sudo fallocate -l 2G /swapfile"  # 2GB 스왑 파일 생성
# execute_command "sudo chmod 600 /swapfile"
# execute_command "sudo mkswap /swapfile"
# execute_command "sudo swapon /swapfile"
# execute_command "free -m"


if [ -f "/swapfile" ]; then
    log_message "기존 swap 파일이 존재합니다"
    swapoff /swapfile
    rm -f /swapfile
    execute_command "free -m"

else
    execute_command "dd if=/dev/zero of=/swapfile bs=1M count=4096"
    execute_command "free -m"
    execute_command "chmod 600 /swapfile"
    execute_command "mkswap /swapfile"
    execute_command "swapon /swapfile"
    execute_command "swapon --show"
    execute_command "echo '/swapfile swap swap defaults 0 0' >> /etc/fstab"
    execute_command "free -m"
fi

execute_command "sudo dnf install zram-generator -y"
execute_command "sudo tee /etc/systemd/zram-generator.conf << EOF
[zram0]
zram-size = ram / 2
compression-algorithm = lz4
EOF"

execute_command "sudo systemctl daemon-reload"
execute_command "sudo systemctl start systemd-zram-setup@zram0.service"

log_message "ZRAM 세팅을 검사합니다."

execute_command "sudo zramctl"
execute_command "sudo swapon --show"
execute_command "free -h"

log_message "ZRAM 설치 완료."

# 시스템 업데이트
execute_command "yum update -y"

# 패키지 설치
execute_command "yum install gcc openssl-devel bzip2-devel libffi-devel zlib-devel wget make sqlite-devel -y"

# 파이썬 설치
execute_command "cd /usr/src"

# Python 소스 다운로드 전에 확인
if [ -f "Python-$PYTHON_VER.tgz" ]; then
    log_message "이미 Python-$PYTHON_VER.tgz 파일이 존재합니다"
else
    log_message "Python-$PYTHON_VER.tgz 파일 다운로드 시작"
    execute_command "wget https://www.python.org/ftp/python/$PYTHON_VER/Python-$PYTHON_VER.tgz"
    #wget https://www.python.org/ftp/python/$PYTHON_VER/Python-$PYTHON_VER.tgz
fi

if [ -f "Python-$PYTHON_VER" ]; then
    log_message "압축이 이미 해제된 것 같습니다"
else
    execute_command "tar xzf Python-$PYTHON_VER.tgz"
fi

execute_command "cd Python-$PYTHON_VER"

execute_command "make clean"

execute_command "./configure --enable-optimizations --enable-loadable-sqlite-extensions"
execute_command "make -j $JOBS"
execute_command "make altinstall"

# 심볼릭 링크
if [ -L "/usr/local/bin/python" ]; then
    log_message "기존 python 심볼릭 링크 제거"
    rm -f /usr/local/bin/python
fi



log_message "${YELLOW}심볼릭 링크 생성...${NC}"
execute_command "cd"
execute_command "cd /usr/local/bin/"

execute_command "sudo ln -s python$MAIN_PYTHON_VER python"
execute_command "sudo ln -s python$MAIN_PYTHON_VER python3"
execute_command "sudo ln -s pip$MAIN_PYTHON_VER pip"
execute_command "sudo ln -s pip$MAIN_PYTHON_VER pip3"
execute_command "ls -al"
log_message "${GREEN}심볼릭 링크 생성 완료.${NC}"

# # 환경변수
# echo -e "${YELLOW}환경변수 추가...${NC}"
# echo "alias python3='/usr/local/bin/python$MAIN_PYTHON_VER'" >> /etc/profile
# echo "alias python='/usr/local/bin/python$MAIN_PYTHON_VER'" >> /etc/profile
# echo "alias pip='/usr/local/bin/pip$MAIN_PYTHON_VER'" >> /etc/profile
# echo "alias pip3='/usr/local/bin/pip$MAIN_PYTHON_VER'" >> /etc/profile
# echo -e "${GREEN}환경변수 추가 완료.${NC}"

execute_command "source /etc/profile"
execute_command "python -V"

# log_message "${GREEN}파이썬 설치 완료.${NC} " $(python -V)

cleanup() {
    log_message "정리 작업 시작..."
    cd /usr/src
    rm -rf Python-$PYTHON_VER.tgz
    rm -rf Python-$PYTHON_VER
    log_message "정리 작업 완료"
}

trap cleanup EXIT

execute_command "cd"

execute_command "sudo yum install lrzsz nano tmux -y"

log_message "${GREEN}패키지 설치 완료.${NC}"

####################################################################
# sudo -u $USERNAME bash -c 'source /etc/profile'
# sudo -u rocky python3 -V
# echo -e "${GREEN} $USERNAME 사용자의 파이썬 버전${NC}: " $(python -V)

log_message "${YELLOW}자동화 스크립트 종료${NC}"

execute_command "curl 'https://api.telegram.org/bot$TG_ALARM_TOKEN/sendMessage?chat_id=$CHAT_ID&text=Linux bash script complete.'"

exit 0