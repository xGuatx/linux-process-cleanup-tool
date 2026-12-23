#!/bin/bash
#
# GuatX - Nettoyage Processus Orphelins et Zombies
# Detecte et termine les processus orphelins, zombies et bloques
#

set -e

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${CYAN}════════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}  GuatX - Nettoyage Processus Orphelins${NC}"
echo -e "${CYAN}════════════════════════════════════════════════════════════════${NC}"
echo ""

KILLED=0
ZOMBIES=0

# ============================================================
# [1/4] Detection processus zombies
# ============================================================
echo -e "${BLUE}[1/4] Detection processus zombies${NC}"
echo "────────────────────────────────────────────────────────────────"

ZOMBIE_PIDS=$(ps -eo pid,stat,cmd | awk '$2 ~ /Z/ {print $1}')

if [ -n "$ZOMBIE_PIDS" ]; then
    echo -e "${YELLOW}! Processus zombies detectes:${NC}"
    ps -eo pid,ppid,stat,etime,cmd | awk 'NR == 1 || $3 ~ /^Z/'
    echo ""

    for PID in $ZOMBIE_PIDS; do
        # Ne pas utiliser le nom PPID : c'est une variable en lecture seule de bash
        PARENT=$(ps -o ppid= -p $PID 2>/dev/null | tr -d ' ' || true)
        if [ -n "$PARENT" ]; then
            echo -e "${CYAN}-> Zombie PID $PID (parent: $PARENT)${NC}"
            # Tenter de tuer le parent pour nettoyer le zombie
            if [ "$PARENT" -le 2 ] || [ "$PARENT" = "$$" ] || [ "$PARENT" = "$PPID" ]; then
                echo "  Parent $PARENT protege, non termine"
            else
                kill -15 "$PARENT" 2>/dev/null && echo "  SIGTERM envoye au parent $PARENT" || true
            fi
            ZOMBIES=$((ZOMBIES + 1))
        fi
    done
else
    echo -e "${GREEN}* Aucun processus zombie detecte${NC}"
fi

echo ""

# ============================================================
# [2/4] Detection processus node orphelins
# ============================================================
echo -e "${BLUE}[2/4] Detection processus node orphelins${NC}"
echo "────────────────────────────────────────────────────────────────"

# Trouver processus node de plus de 24h (executable nomme node, pas node_exporter etc.)
OLD_NODE=$(ps -eo pid,etime,args | awk '$3 ~ /^([^ ]*\/)?node$/ {
    # Parse elapsed time
    split($2, a, "-")
    if (length(a) == 2) {
        # Format: days-HH:MM:SS
        days = a[1]
        if (days >= 1) print $1
    }
}')

if [ -n "$OLD_NODE" ]; then
    echo -e "${YELLOW}! Processus node anciens (>24h):${NC}"
    for PID in $OLD_NODE; do
        ps -p $PID -o pid,ppid,etime,cmd 2>/dev/null || continue

        # Verifier si c'est le processus actuel
        if [ "$PID" != "$$" ] && [ "$PID" != "$PPID" ]; then
            echo -e "${CYAN}-> Terminaison PID $PID...${NC}"
            kill -15 $PID 2>/dev/null || true
            sleep 2

            # Si toujours actif, kill -9
            if ps -p $PID > /dev/null 2>&1; then
                echo -e "${YELLOW}  SIGTERM ignore, envoi SIGKILL...${NC}"
                kill -9 $PID 2>/dev/null || true
            fi

            if ! ps -p $PID > /dev/null 2>&1; then
                echo -e "${GREEN}  * Processus $PID termine${NC}"
                KILLED=$((KILLED + 1))
            fi
        fi
    done
else
    echo -e "${GREEN}* Aucun processus node ancien detecte${NC}"
fi

echo ""

# ============================================================
# [3/4] Detection processus bloques (D state)
# ============================================================
echo -e "${BLUE}[3/4] Detection processus bloques (uninterruptible sleep)${NC}"
echo "────────────────────────────────────────────────────────────────"

BLOCKED=$(ps -eo pid,stat,etime,cmd | awk '$2 ~ /^D/ {print $1}')

if [ -n "$BLOCKED" ]; then
    echo -e "${YELLOW}! Processus bloques detectes:${NC}"
    ps -eo pid,ppid,stat,etime,cmd | awk 'NR == 1 || $3 ~ /^D/'
    echo ""
    echo -e "${RED}! Processus en etat D non killables (attente I/O kernel)${NC}"
    echo "  Action recommandee: Verifier systeme de fichiers / redemarrer"
else
    echo -e "${GREEN}* Aucun processus bloque detecte${NC}"
fi

echo ""

# ============================================================
# [4/4] Nettoyage fichiers locks orphelins
# ============================================================
echo -e "${BLUE}[4/4] Nettoyage fichiers locks orphelins${NC}"
echo "────────────────────────────────────────────────────────────────"

LOCK_FILES=$(find /tmp /var/tmp -name "*.lock" -mtime +1 2>/dev/null | wc -l)

if [ "$LOCK_FILES" -gt 0 ]; then
    echo -e "${YELLOW}! $LOCK_FILES fichiers .lock anciens (>24h) trouves${NC}"
    find /tmp /var/tmp -name "*.lock" -mtime +1 -ls 2>/dev/null | head -10

    read -p "Supprimer ces fichiers locks? (y/N): " -n 1 -r || true
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        find /tmp /var/tmp -name "*.lock" -mtime +1 -delete 2>/dev/null
        echo -e "${GREEN}* Fichiers locks supprimes${NC}"
    else
        echo -e "${YELLOW}! Nettoyage annule${NC}"
    fi
else
    echo -e "${GREEN}* Aucun fichier lock orphelin detecte${NC}"
fi

echo ""

# ============================================================
# Resume
# ============================================================
echo -e "${CYAN}════════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}  Resume du nettoyage${NC}"
echo -e "${CYAN}════════════════════════════════════════════════════════════════${NC}"
echo ""

echo -e "${GREEN}* Processus termines: $KILLED${NC}"
echo -e "${GREEN}* Zombies detectes: $ZOMBIES${NC}"

echo ""
echo -e "${BLUE}Processus actifs (node):${NC}"
ps -eo pid,ppid,stat,etime,cmd | grep node | grep -v grep || echo "  Aucun"

echo ""
echo -e "${GREEN}* Nettoyage termine${NC}"
