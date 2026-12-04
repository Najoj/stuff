import sys


def nof_uniqs(line):
    n = 0
    counted = []
    for l in line:
        if l not in counted:
            n += line.count(l) - 1  # subtract 1 to remove itself
            counted.append(l)
    return n


for line in sys.stdin.readlines():
    line = line.strip()
    n = nof_uniqs(line)
    print(n, line)
