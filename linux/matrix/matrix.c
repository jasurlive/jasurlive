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

#define FRAME_MS 150 // 10 fps: every frame wakes the CPU and the GPU
#define LEVELS 6     // brightness steps in a tail; fewer = fewer cells to redraw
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
    printf("\033[0m\033[?1004l\033[?7h\033[?25h\033[?1049l");
    fflush(stdout);
    tcsetattr(STDIN_FILENO, TCSAFLUSH, &saved);
}

static void respawn(Drop *d, int rows) {
    d->speed = rnd(0.25f, 1.0f);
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
    printf("\033[?1049h\033[?25l\033[?7l\033[?1004h"); // alt screen, hide cursor, no wrap, focus events

    char cmd[CMD_MAX] = "";
    int cmd_len = -1;
    int rows = 0, cols = 0, paused = 0, prompt_dirty = 0;
    Drop *drops = NULL;
    char *grid = NULL;            // the 0/1 in each cell
    unsigned char *shown = NULL;  // what the terminal shows: 0 blank, else level * 2 + bit

    char color[LEVELS + 2][24]; // 1 = darkest tail, LEVELS + 1 = head
    for (int i = 1; i <= LEVELS; i++) {
        float f = (float)i / LEVELS;
        f *= f;
        snprintf(color[i], sizeof color[i], "\033[38;2;%d;%d;%dm", (int)(colors[c].r * f),
                 (int)(colors[c].g * f), (int)(colors[c].b * f));
    }
    strcpy(color[LEVELS + 1], "\033[38;2;235;255;245m");

    while (!quit) {
        if (resized) {
            struct winsize w = {0};
            resized = 0;
            ioctl(STDOUT_FILENO, TIOCGWINSZ, &w);
            rows = w.ws_row ? w.ws_row : 24;
            cols = ((w.ws_col ? w.ws_col : 80) + GAP - 1) / GAP;
            free(drops);
            free(grid);
            free(shown);
            drops = malloc(cols * sizeof *drops);
            grid = malloc((size_t)rows * cols);
            shown = calloc(rows, cols);
            if (!drops || !grid || !shown) return 1;
            for (int x = 0; x < cols; x++) {
                respawn(&drops[x], rows);
                if (paused) drops[x].y = rnd(0, rows); // don't freeze on an empty screen
            }
            prompt_dirty = 1;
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

        // Only send cells that changed since the last frame.
        printf("\033[?2026h"); // synchronized update: no tearing where supported
        int last = 0;          // color the terminal is currently using
        for (int y = 0; y < rows - (cmd_len >= 0); y++) { // the prompt covers the last row
            for (int x = 0; x < cols; x++) {
                int i = y * cols + x, len = drops[x].len, level = 0;
                int dist = (int)drops[x].y - y;
                if (drops[x].y >= 0 && dist >= 0 && dist < len)
                    level = dist ? 1 + (len - dist) * LEVELS / (len + 1) : LEVELS + 1;
                int cell = level ? level * 2 + (grid[i] & 1) : 0;
                if (cell == shown[i]) continue;
                shown[i] = cell;
                if (level && level != last) fputs(color[last = level], stdout);
                printf("\033[%d;%dH%c", y + 1, x * GAP + 1, level ? grid[i] : ' ');
            }
        }
        if (cmd_len >= 0 && prompt_dirty)
            printf("\033[%d;1H\033[0m:%s\033[7m \033[0m\033[K", rows, cmd);
        prompt_dirty = 0;
        printf("\033[?2026l");
        fflush(stdout);

        // While the terminal is unfocused, sleep until a key, a resize or focus.
        struct pollfd p = {STDIN_FILENO, POLLIN, 0};
        if (poll(&p, 1, paused ? -1 : FRAME_MS) > 0) {
            char keys[64];
            ssize_t got = read(STDIN_FILENO, keys, sizeof keys);
            if (got <= 0) quit = 1;
            int was_open = cmd_len >= 0;
            for (ssize_t i = 0; i < got; i++) {
                if (got - i >= 3 && keys[i] == 27 && keys[i + 1] == '[' &&
                    (keys[i + 2] == 'I' || keys[i + 2] == 'O')) { // focus in / out
                    paused = keys[i + 2] == 'O';
                    i += 2;
                } else on_key(keys[i], cmd, &cmd_len);
            }
            prompt_dirty = 1;
            if (was_open && cmd_len < 0) { // prompt closed: repaint the row it covered
                printf("\033[%d;1H\033[0m\033[K", rows);
                memset(shown + (rows - 1) * cols, 0, cols);
            }
        }
    }
    free(drops);
    free(grid);
    free(shown);
    return 0;
}
