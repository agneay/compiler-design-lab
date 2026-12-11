# Problem 2 - Network Packet Header Analyzer

## Aim
To develop a Lex program that analyses a text-based network packet dump, validates each header field and classifies the packets.

## Problem Statement
Recognise IPv4 addresses and validate their four octets; identify the protocols TCP, UDP and ICMP; validate port numbers in the range 0-65535; identify the packet version and length; detect invalid IP addresses, malformed fields and missing mandatory fields; and generate a packet classification report. Keep counts of TCP, UDP and ICMP packets across multiple packet records.

## Regular Expressions and Major Rules
| Pattern | Purpose |
|---|---|
| `"PACKET"{WS}*"{"` | start of a packet record: enter start condition PKT |
| `<PKT>"VERSION"{WS}*":"` and the other field names | known header field: remember which field, enter VAL to read its value |
| `<PKT>[A-Za-z_]+{WS}*":"` | any other `NAME:` is an unknown field |
| `<PKT>[^ \t\r\n}:][^\n:]*` | a line with no colon is a malformed field line |
| `<PKT>"}"` | end of the packet: check mandatory fields and print the report |
| `OCTET = 25[0-5]\|2[0-4][0-9]\|1[0-9][0-9]\|[1-9]?[0-9]` | one valid octet 0-255 (no leading zeros) |
| `<VAL>{IPV4}{WS}*/\n` with `IPV4 = {OCTET}"."{OCTET}"."{OCTET}"."{OCTET}` | a valid IPv4 address filling the rest of the line |
| `<VAL>{DOTTED}{WS}*/\n` with `DOTTED = [0-9]{1,3}("."[0-9]{1,3}){3}` | looks like an address but an octet is above 255: invalid IP |
| `<VAL>{NUM}{WS}*/\n` | numeric value: version, port (0-65535) or length (20-65535) checked in C |
| `<VAL>{WORD}{WS}*/\n` | protocol name, checked against TCP / UDP / ICMP |
| `<VAL>[^ \t\r\n][^\n]*` | anything else (e.g. `80abc`, `10.0.0`) is a malformed value |

## Design (start conditions and C logic)
- Three exclusive start conditions: **PKT** (inside the braces), **VAL** (reading one field's value) and **SKIP** (ignoring the value of an unknown field). The trailing context `/\n` makes a value rule match only when the value fills the rest of the line.
- Rule order matters: the strict `{IPV4}` rule is listed before `{DOTTED}`, so an address with valid octets always takes the first rule.
- A `present[]` array detects duplicate and missing fields. PORT is mandatory for TCP and UDP and flagged as unused for ICMP.
- In C, `bad_octet()` finds which octet is out of range, `ip_scope()` labels an address private, public, loopback or multicast, and `service()` names well-known ports (HTTPS, DNS, SSH, ...). `value_text()` trims the value using `yyleng`.
- Running counters keep the TCP / UDP / ICMP totals across all packet records.

## Test Cases
- **Test Case 1 (valid):** the sample TCP packet plus a UDP (DNS) packet and an ICMP packet.
- **Test Case 2 (invalid):** IP version 6, octet 256, a 3-part address, an unknown protocol and port 70000; missing DESTINATION and PORT, length 12 and an unknown CHECKSUM field; a duplicate SOURCE, a field with no colon, a malformed port and an empty LENGTH; a packet with no closing brace.

## Compilation and Execution
```bash
flex packet.l
gcc lex.yy.c -o packet
./packet < input1.txt
./packet < input2.txt
```

## Result
The Lex program validated every packet field, classified the valid packets, kept the TCP/UDP/ICMP counts across records and reported every malformed or missing field in the invalid test case.
