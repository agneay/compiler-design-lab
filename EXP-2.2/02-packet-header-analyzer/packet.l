/* Problem 2: Network Packet Header Analyzer
 *
 * Name    : Agneay B Nair
 * Roll No : CH.SC.U4CSE24102
 * Course  : 23CSE314 - Compiler Design Laboratory (LEX Assessment Part II)
 * Date    : 04/12/2026
 *
 * Reads text packet dumps of the form   PACKET { FIELD: value ... }
 * and for every packet validates the IPv4 addresses (all four octets),
 * protocol (TCP/UDP/ICMP), port range 0-65535, version and length, reports
 * malformed / duplicate / missing fields and classifies the packet.
 * Start conditions:  PKT = inside a packet's braces,  VAL = reading the value
 * of one field.  Counts of TCP, UDP and ICMP packets are kept across records.
 */
%option noyywrap yylineno
%x PKT VAL SKIP

%{
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

enum { F_VERSION, F_SOURCE, F_DEST, F_PROTOCOL, F_PORT, F_LENGTH, NFIELD };
const char *fname[] = { "VERSION", "SOURCE", "DESTINATION", "PROTOCOL", "PORT", "LENGTH" };

int field;                     /* field whose value is being read        */
int present[NFIELD];
char src[32], dst[32], proto[16];
long version = -1, port = -1, length = -1;
int errors, pkt_no, pkt_line, got_value;
int n_tcp, n_udp, n_icmp, n_unknown, n_valid, n_invalid;

void perr(const char *fmt, const char *arg)
{
    printf("    [line %d] ERROR: ", yylineno);
    printf(fmt, arg);
    printf("\n");
    errors++;
}

/* copy yytext without trailing blanks (uses yyleng) */
void value_text(char *dst_buf, int size)
{
    int n = yyleng;
    while (n > 0 && (yytext[n - 1] == ' ' || yytext[n - 1] == '\t' || yytext[n - 1] == '\r')) n--;
    if (n >= size) n = size - 1;
    memcpy(dst_buf, yytext, n);
    dst_buf[n] = '\0';
}

const char *ip_scope(const char *ip)
{
    int a, b;
    sscanf(ip, "%d.%d", &a, &b);
    if (a == 10 || (a == 172 && b >= 16 && b <= 31) || (a == 192 && b == 168)) return "private";
    if (a == 127) return "loopback";
    if (a >= 224 && a <= 239) return "multicast";
    return "public";
}

const char *service(long p)
{
    switch (p) {
    case 20: case 21: return "FTP";   case 22: return "SSH";    case 23: return "Telnet";
    case 25: return "SMTP";           case 53: return "DNS";    case 67: case 68: return "DHCP";
    case 80: return "HTTP";           case 110: return "POP3";  case 123: return "NTP";
    case 143: return "IMAP";          case 443: return "HTTPS"; case 3306: return "MySQL";
    case 8080: return "HTTP-alt";     default: return NULL;
    }
}

void start_packet(void)
{
    pkt_no++; pkt_line = yylineno; errors = 0;
    memset(present, 0, sizeof present);
    src[0] = dst[0] = proto[0] = '\0';
    version = port = length = -1;
    printf("\nPACKET %d (line %d)\n", pkt_no, pkt_line);
}

void end_packet(int closed)
{
    if (!closed) perr("%s", "missing closing '}' for packet");
    for (int f = 0; f < NFIELD; f++) {
        if (f == F_PORT) continue;                        /* depends on protocol */
        if (!present[f]) perr("missing mandatory field %s", fname[f]);
    }
    int needs_port = strcmp(proto, "TCP") == 0 || strcmp(proto, "UDP") == 0;
    if (needs_port && !present[F_PORT]) perr("missing mandatory field PORT for %s", proto);
    if (strcmp(proto, "ICMP") == 0 && present[F_PORT])
        printf("    WARNING: PORT is not used by ICMP packets\n");

    printf("  ---------- Packet Classification Report ----------\n");
    printf("  Version       : %s\n", version == 4 ? "IPv4" : "invalid / missing");
    printf("  Source        : %s", src[0] ? src : "-");
    if (src[0]) printf(" (%s)", ip_scope(src));
    printf("\n  Destination   : %s", dst[0] ? dst : "-");
    if (dst[0]) printf(" (%s)", ip_scope(dst));
    printf("\n  Protocol      : %s\n", proto[0] ? proto : "-");
    if (port >= 0) {
        const char *svc = service(port);
        printf("  Port          : %ld (%s%s%s)\n", port,
               port <= 1023 ? "well-known" : port <= 49151 ? "registered" : "dynamic",
               svc ? ", " : "", svc ? svc : "");
    }
    if (length >= 0) printf("  Length        : %ld bytes\n", length);
    if (src[0] && dst[0])
        printf("  Traffic       : %s -> %s\n", ip_scope(src), ip_scope(dst));
    printf("  Errors        : %d\n", errors);
    printf("  Status        : %s\n", errors ? "MALFORMED PACKET" : "VALID PACKET");

    if (!strcmp(proto, "TCP")) n_tcp++;            /* running protocol counts */
    else if (!strcmp(proto, "UDP")) n_udp++;
    else if (!strcmp(proto, "ICMP")) n_icmp++;
    else n_unknown++;
    if (errors) n_invalid++; else n_valid++;
}

void set_field(int f)
{
    if (present[f]) perr("duplicate field %s", fname[f]);
    present[f] = 1;
    field = f;
    got_value = 0;
}

/* checks each octet of an a.b.c.d candidate; returns index of bad octet or -1 */
int bad_octet(const char *ip)
{
    int o[4];
    if (sscanf(ip, "%d.%d.%d.%d", &o[0], &o[1], &o[2], &o[3]) != 4) return 0;
    for (int i = 0; i < 4; i++) if (o[i] > 255) return i;
    return -1;
}
%}

WS        [ \t\r]
OCTET     25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9]?[0-9]
IPV4      {OCTET}"."{OCTET}"."{OCTET}"."{OCTET}
DOTTED    [0-9]{1,3}"."[0-9]{1,3}"."[0-9]{1,3}"."[0-9]{1,3}
NUM       [0-9]+
WORD      [A-Za-z]+

%%

"PACKET"{WS}*"{"            { start_packet(); BEGIN(PKT); }
{WS}+|\n                    ;
[^ \t\r\n][^\n]*            { printf("[line %d] ERROR: text outside a packet: %s\n", yylineno, yytext); }

<PKT>"VERSION"{WS}*":"      { set_field(F_VERSION);  BEGIN(VAL); }
<PKT>"SOURCE"{WS}*":"       { set_field(F_SOURCE);   BEGIN(VAL); }
<PKT>"DESTINATION"{WS}*":"  { set_field(F_DEST);     BEGIN(VAL); }
<PKT>"PROTOCOL"{WS}*":"     { set_field(F_PROTOCOL); BEGIN(VAL); }
<PKT>"PORT"{WS}*":"         { set_field(F_PORT);     BEGIN(VAL); }
<PKT>"LENGTH"{WS}*":"       { set_field(F_LENGTH);   BEGIN(VAL); }
<PKT>[A-Za-z_]+{WS}*":"     { yytext[strcspn(yytext, " \t:")] = '\0'; perr("unknown field '%s'", yytext); BEGIN(SKIP); }
<PKT>"}"                    { end_packet(1); BEGIN(INITIAL); }
<PKT>"PACKET"{WS}*"{"       { end_packet(0); start_packet(); }
<PKT>{WS}+|\n               ;
<PKT>[^ \t\r\n}:][^\n:]*    { perr("malformed field line '%s' (expected FIELD: value)", yytext); }
<PKT>":"[^\n]*              ;   /* rest of a line already reported as malformed */
<PKT><<EOF>>                { end_packet(0); return 0; }

<SKIP>[^\n]*                ;   /* value of an unknown field */
<SKIP>\n                    { BEGIN(PKT); }
<SKIP><<EOF>>               { end_packet(0); return 0; }

<VAL>{IPV4}{WS}*/\n         { got_value = 1;
                              if (field != F_SOURCE && field != F_DEST) perr("IPv4 address not expected for %s", fname[field]);
                              else { char *t = field == F_SOURCE ? src : dst; value_text(t, 32);
                                     printf("  %-12s: %-16s IPv4 address (valid octets)\n", fname[field], t); } }
<VAL>{DOTTED}{WS}*/\n       { char ip[32]; value_text(ip, 32); got_value = 1;
                              char m[128]; sprintf(m, "invalid IPv4 address %s (octet %d out of 0-255)", ip, bad_octet(ip) + 1);
                              perr("%s", m); }
<VAL>{NUM}{WS}*/\n          { long v = atol(yytext); got_value = 1;
                              switch (field) {
                              case F_VERSION: version = v;
                                  if (v == 4) printf("  %-12s: %-16ld IP version 4\n", "VERSION", v);
                                  else perr("unsupported IP version %s (expected 4)", yytext);
                                  break;
                              case F_PORT:
                                  if (yyleng > 6 || v > 65535) perr("port %s out of range 0-65535", yytext);
                                  else { port = v; printf("  %-12s: %-16ld valid port\n", "PORT", v); }
                                  break;
                              case F_LENGTH:
                                  if (v < 20 || v > 65535) perr("length %s out of range 20-65535 bytes", yytext);
                                  else { length = v; printf("  %-12s: %-16ld total length in bytes\n", "LENGTH", v); }
                                  break;
                              default: perr("number not valid here: %s", yytext);
                              } }
<VAL>{WORD}{WS}*/\n         { got_value = 1;
                              if (field != F_PROTOCOL) perr("unexpected word value '%s'", yytext);
                              else { value_text(proto, 16);
                                     if (!strcmp(proto, "TCP") || !strcmp(proto, "UDP") || !strcmp(proto, "ICMP"))
                                         printf("  %-12s: %-16s protocol recognised\n", "PROTOCOL", proto);
                                     else { perr("unknown protocol '%s' (expected TCP, UDP or ICMP)", proto); proto[0] = '\0'; } } }
<VAL>{WS}+                  ;
<VAL>\n                     { if (!got_value) perr("field %s has no value", fname[field]); BEGIN(PKT); }
<VAL>[^ \t\r\n][^\n]*       { got_value = 1; char m[96]; snprintf(m, sizeof m, "malformed value '%s' for %s", yytext, fname[field]); perr("%s", m); }
<VAL><<EOF>>                { end_packet(0); return 0; }

%%

int main(int argc, char *argv[])
{
    if (argc > 1 && !(yyin = fopen(argv[1], "r"))) { perror(argv[1]); return 1; }
    printf("Name: Agneay B Nair    Roll No: CH.SC.U4CSE24102\n\n");
    printf("NETWORK PACKET HEADER ANALYZER\n");
    yylex();
    printf("\n================ Traffic Summary ================\n");
    printf("Packets processed : %d\n", pkt_no);
    printf("TCP packets       : %d\n", n_tcp);
    printf("UDP packets       : %d\n", n_udp);
    printf("ICMP packets      : %d\n", n_icmp);
    printf("Unknown protocol  : %d\n", n_unknown);
    printf("Valid packets     : %d\n", n_valid);
    printf("Malformed packets : %d\n", n_invalid);
    return 0;
}
