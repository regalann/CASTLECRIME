#!/usr/bin/env python3
"""tests/trial.sh --homes: her oyun ayrı bir evdeymiş gibi ayrı ağdadır. Linux ister, root çalıştırır.

Her evde modemin verdiği adres (hepsinde 192.168.1.x) ve Radmin'in verdiği gibi 26 ile başlayan bir adres vardır.
Evlerin arasındaki sanal ağı bu program taşır: gecikme, kayıp, dar yükleme hattı. İlk ev odayı kurandır.
  homes.py <ilk evin yüklemesi, Mbit/sn>
"""
import fcntl, heapq, os, random, select, signal, struct, subprocess, sys, time

HOMES = 5
DELAY, JITTER, LOSS = 0.020, 0.008, 0.005   # sn, sn, oran; tek yön
UPLOAD = 5e6                                # bit/sn, öteki evler
QUEUE = 0.3                                 # sn; modemde bundan çok bekleyecek paket düşer
WRAPPING = 70                               # bayt, sanal ağın her pakete eklediği
TUNSETIFF, TAP, NO_HEADER = 0x400454CA, 0x0002, 0x1000


def run(command):
    subprocess.run(command, shell=True, check=True)


def address(home, card):
    return f"192.168.1.{10 + home}" if card == "modem" else f"26.{37 * home}.{11 * home}.{100 + home}"


def build(home, here):
    """Evin ağını kurar, sanal ağının ucunu döndürür."""
    run(f"ip netns del ev{home} 2>/dev/null; ip netns add ev{home}")
    inside = os.open(f"/run/netns/ev{home}", os.O_RDONLY)
    os.setns(inside, os.CLONE_NEWNET)
    ends = {}
    for card, bits in {"modem": 24, "radmin": 8}.items():
        ends[card] = os.open("/dev/net/tun", os.O_RDWR | os.O_NONBLOCK)
        fcntl.ioctl(ends[card], TUNSETIFF, struct.pack("16sH22x", card.encode(), TAP | NO_HEADER))
        run(f"ip addr add {address(home, card)}/{bits} dev {card} && ip link set {card} up")
    run("ip link set lo up; ip route add default via 192.168.1.1 dev modem")
    os.setns(here, os.CLONE_NEWNET)
    os.close(inside)
    return ends["radmin"], ends["modem"]


def carry(ends, upload):
    where, waiting, order = {}, [], 0
    free_at = [0.0] * HOMES     # evin yükleme hattının boşalacağı an
    sent, dropped, longest = 0, 0, 0.0
    while running:
        now = time.monotonic()
        while waiting and waiting[0][0] <= now:
            _, _, goal, frame = heapq.heappop(waiting)
            os.write(ends[goal], frame)
        ready, _, _ = select.select(ends, [], [], max(min(waiting[0][0] - now, 0.2), 0.0) if waiting else 0.2)
        now = time.monotonic()
        for end in ready:
            home = ends.index(end)
            frame = os.read(end, 2048)
            to, sender = frame[:6], frame[6:12]
            where[sender] = home
            for goal in [where[to]] if to in where else [i for i in range(HOMES) if i != home]:
                wait = max(free_at[home] - now, 0.0)
                if home == 0:
                    sent += 1
                    longest = max(longest, wait)
                if wait > QUEUE:
                    dropped += home == 0
                    continue
                free_at[home] = now + wait + (len(frame) + WRAPPING) * 8 / upload[home]
                if random.random() >= LOSS:
                    order += 1
                    heapq.heappush(waiting, (free_at[home] + DELAY + random.random() * JITTER, order, goal, frame))
    print(f"  Odayı kuranın hattı ({upload[0] / 1e6:g} Mbit/sn): {sent} paketin {dropped} tanesi sığmadı, en çok {longest * 1000:.0f} ms bekletti.")


def stop(*_):
    global running
    running = False


running = True
signal.signal(signal.SIGTERM, stop)
here = os.open("/proc/self/ns/net", os.O_RDONLY)
cards = [build(home, here) for home in range(1, HOMES + 1)]
print("hazır", address(1, "radmin"), flush=True)
carry([card[0] for card in cards], [float(sys.argv[1]) * 1e6] + [UPLOAD] * (HOMES - 1))
for home in range(1, HOMES + 1):
    run(f"ip netns del ev{home}")
