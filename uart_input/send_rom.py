"""
send_rom.py - load a CHIP-8 ROM (.ch8) into the FPGA over the same UART wire.

Usage (Windows):   python send_rom.py COM3 roms\2-ibm-logo.ch8

Steps on the board:
  1. SW[0] DOWN  (load mode: every byte received is written to memory, from 0x200 up)
  2. Press KEY[0] once (reset), then run this script.
  3. When it says "done", flip SW[0] UP (run mode). The game starts at 0x200.
  4. Then run:  python send_keys.py COM3 pad   (controller keys)
"""
import sys
import time

MAX_ROM = 0x1000 - 0x200  # memory 0x200..0xFFF = 3584 bytes
BAUD = 115200


def main():
    if len(sys.argv) != 3:
        print(__doc__)
        sys.exit(1)
    port, path = sys.argv[1], sys.argv[2]
    with open(path, "rb") as f:
        rom = f.read()
    if len(rom) > MAX_ROM:
        print("ROM is %d bytes; max is %d" % (len(rom), MAX_ROM))
        sys.exit(1)

    import serial  # pyserial
    with serial.Serial(port, BAUD, bytesize=8, parity="N", stopbits=1) as ser:
        time.sleep(0.2)
        for i in range(0, len(rom), 16):
            ser.write(rom[i:i + 16])
            ser.flush()
            time.sleep(0.01)  # small gap between chunks
        time.sleep(0.2)
    print("sent %d bytes from %s. Now flip SW[0] UP to run." % (len(rom), path))


if __name__ == "__main__":
    main()
