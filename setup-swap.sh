
#!/bin/bash

set -e

# Проверка root
if [[ $EUID -ne 0 ]]; then
	echo "Запустите скрипт от root: sudo bash setup-swap.sh"
	exit 1
fi

echo "=================================="
echo "       SWAP CONFIGURATION"
echo "=================================="

# Запрос размера
while true; do
	read -rp "Введите размер SWAP в GB (например, 4): " SWAP_SIZE

	if [[ "$SWAP_SIZE" =~ ^[1-9][0-9]*$ ]]; then
		break
	fi

	echo "Ошибка: введите целое число больше 0."
done

SWAP_FILE="/swapfile"
FSTAB="/etc/fstab"
SYSCTL="/etc/sysctl.conf"

echo
echo "Настройка SWAP: ${SWAP_SIZE}G"
echo

# Отключение всего активного SWAP
echo "[1/6] Отключение старого SWAP..."
swapoff -a

# Удаление старых записей SWAP из fstab
echo "[2/6] Очистка /etc/fstab..."

cp "$FSTAB" "${FSTAB}.bak"

sed -i '\|^[[:space:]]*/swapfile[[:space:]]|d' "$FSTAB"

# Удаление старого swapfile
if [[ -f "$SWAP_FILE" ]]; then
	echo "Удаление старого /swapfile..."
	rm -f "$SWAP_FILE"
fi

# Создание нового SWAP
echo "[3/6] Создание SWAP ${SWAP_SIZE}G..."

fallocate -l "${SWAP_SIZE}G" "$SWAP_FILE"
chmod 600 "$SWAP_FILE"
mkswap "$SWAP_FILE"
swapon "$SWAP_FILE"

# Добавление записи в fstab
echo "[4/6] Обновление /etc/fstab..."

echo "$SWAP_FILE none swap sw 0 0" >> "$FSTAB"

# Настройка swappiness
echo "[5/6] Настройка vm.swappiness=20..."

if grep -qE '^[[:space:]]*vm\.swappiness[[:space:]]*=' "$SYSCTL"; then
	sed -i 's/^[[:space:]]*vm\.swappiness[[:space:]]*=.*/vm.swappiness=20/' "$SYSCTL"
else
	echo "vm.swappiness=20" >> "$SYSCTL"
fi

# Применение настроек
echo "[6/6] Применение настроек..."

sysctl -p
mount -a

echo
echo "=================================="
echo "       SWAP CONFIGURED!"
echo "=================================="

echo
echo "Текущий SWAP:"
swapon --show

echo
echo "Параметр swappiness:"
sysctl vm.swappiness

echo
echo "Готово!"
