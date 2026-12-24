// matrix - minimal digital rain.   usage: matrix [green|blue|red|purple|gold|white]
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <termios.h>
#include <time.h>
#include <unistd.h>

#define FRAME_MS 33
#define GAP 2       // draw a stream every GAP columns

#define CMD_MAX 16

typedef struct { float y, speed; int len; } Drop;

static const struct { const char *name; int r, g, b; } colors[] = {
    {"green", 0, 255, 90},    {"blue", 60, 150, 255}, {"red", 255, 50, 60},
    {"purple", 180, 90, 255}, {"gold", 255, 180, 40}, {"white", 220, 220, 220},
};

static volatile sig_atomic_t quit, resized = 1;
static struct termios saved;

static void on_signal(int s) { if (s == SIGWINCH) resized = 1; else quit = 1; }

static float rnd(float lo, float hi) { return lo + (hi - lo) * rand() / RAND_MAX; }

static void restore(void) {
    printf("\033[0m\033[?7h\033[?25h\033[?1049l");
    fflush(stdout);
    tcsetattr(STDIN_FILENO, TCSAFLUSH, &saved);
}

static void respawn(Drop *d, int rows) {
    d->speed = rnd(0.15f, 0.6f);
    d->len = (int)rnd(rows * 0.3f, rows * 0.9f) + 4;
    d->y = -rnd(0, rows * 0.7f);
}

// Quit on Ctrl-X or a helix-style ":q" + Enter. len is -1 when no prompt is open.
static void on_key(char k, char *cmd, int *len) {
    if (k == 24) quit = 1; // Ctrl-X
    else if (*len < 0) {
        if (k == ':') cmd[*len = 0] = 0;
    } else if (k == '\n' || k == '\r') {
        if (!strcmp(cmd, "q") || !strcmp(cmd, "q!") || !strcmp(cmd, "quit")) quit = 1;
        *len = -1;
    } else if (k == 27) *len = -1; // Esc closes the prompt
    else if (k == 127 || k == 8) {
        if (--*len >= 0) cmd[*len] = 0;
    } else if (k >= ' ' && k < 127 && *len < CMD_MAX - 1) {
        cmd[(*len)++] = k;
        cmd[*len] = 0;
    }
}

int main(int argc, char **argv) {
    int n = sizeof colors / sizeof *colors, c = 0;
    if (argc > 1) {
        while (c < n && strcmp(argv[1], colors[c].name)) c++;
        if (argc > 2 || c == n) {
            fprintf(stderr, "usage: %s [green|blue|red|purple|gold|white]\n", argv[0]);
            return 1;
        }
    }
    if (!isatty(STDOUT_FILENO) || tcgetattr(STDIN_FILENO, &saved)) {
        fprintf(stderr, "matrix: needs a terminal\n");
        return 1;
    }

    srand(time(NULL));
    signal(SIGINT, on_signal);
    signal(SIGTERM, on_signal);
    signal(SIGHUP, on_signal);
    signal(SIGWINCH, on_signal);

    struct termios raw = saved;
    raw.c_lflag &= ~(ICANON | ECHO | ISIG | IEXTEN);
    raw.c_iflag &= ~IXON;
    tcsetattr(STDIN_FILENO, TCSAFLUSH, &raw);
    atexit(restore);
    setvbuf(stdout, NULL, _IOFBF, 1 << 18);
    printf("\033[?1049h\033[?25l\033[?7l"); // alt screen, hide cursor, no wrap

    char cmd[CMD_MAX] = "";
    int cmd_len = -1;
    int rows = 0, cols = 0;
    Drop *drops = NULL;
    char *grid = NULL;

    while (!quit) {
        if (resized) {
            struct winsize w = {0};
            resized = 0;
            ioctl(STDOUT_FILENO, TIOCGWINSZ, &w);
            rows = w.ws_row ? w.ws_row : 24;
            cols = ((w.ws_col ? w.ws_col : 80) + GAP - 1) / GAP;
            free(drops);
            free(grid);
            drops = malloc(cols * sizeof *drops);
            grid = malloc((size_t)rows * cols);
            if (!drops || !grid) return 1;
            for (int x = 0; x < cols; x++) respawn(&drops[x], rows);
            for (int i = 0; i < rows * cols; i++) grid[i] = '0' + rand() % 2;
            printf("\033[0m\033[2J");
        }

        for (int x = 0; x < cols; x++) {
            Drop *d = &drops[x];
            int before = (int)d->y;
            d->y += d->speed;
            int head = (int)d->y;
            if (head != before && head >= 0 && head < rows)
                grid[head * cols + x] = '0' + rand() % 2;
            if (head - d->len > rows) respawn(d, rows);
        }
        for (int i = rows * cols / 150; i > 0; i--) // subtle flicker
            grid[rand() % (rows * cols)] = '0' + rand() % 2;

        printf("\033[?2026h"); // synchronized update: no tearing where supported
        for (int y = 0; y < rows; y++) {
            printf("\033[%d;1H", y + 1);
            for (int x = 0; x < cols; x++) {
                int dist = (int)drops[x].y - y;
                if (drops[x].y < 0 || dist < 0 || dist >= drops[x].len) {
                    putchar(' ');
                } else {
                    float f = 1 - (float)dist / drops[x].len; // 1 at head, 0 at tail
                    f *= f;
                    if (dist == 0) printf("\033[38;2;235;255;245m");
                    else printf("\033[38;2;%d;%d;%dm", (int)(colors[c].r * f),
                                (int)(colors[c].g * f), (int)(colors[c].b * f));
                    putchar(grid[y * cols + x]);
                }
                if (x < cols - 1) printf("%*s", GAP - 1, "");
            }
        }
        if (cmd_len >= 0) printf("\033[%d;1H\033[0m:%s\033[7m \033[0m\033[K", rows, cmd);
        printf("\033[?2026l");
        fflush(stdout);

        struct pollfd p = {STDIN_FILENO, POLLIN, 0};
        if (poll(&p, 1, FRAME_MS) > 0) {
            char keys[64];
            ssize_t got = read(STDIN_FILENO, keys, sizeof keys);
            if (got <= 0) quit = 1;
            for (ssize_t i = 0; i < got; i++) on_key(keys[i], cmd, &cmd_len);
        }
    }
    free(drops);
    free(grid);
    return 0;
}
