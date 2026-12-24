// matrix - minimal digital rain.   usage: matrix [green|blue|red|purple|gold|white]
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <sys/un.h>
#include <termios.h>
#include <time.h>
#include <unistd.h>

#define FRAME_MS 150 // 10 fps: every frame wakes the CPU and the GPU
#define LEVELS 6     // brightness steps in a tail; fewer = fewer cells to redraw
#define GAP 2       // draw a stream every GAP columns

#define CMD_MAX 16
#define LOCK_MS 5000 // how often to check whether the screen is still locked
#define ANCESTORS 32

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

static long now_ms(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec * 1000L + t.tv_nsec / 1000000;
}

// Connect to one of Hyprland's sockets. -1 when not running under Hyprland.
static int hypr_open(const char *name) {
    const char *dir = getenv("XDG_RUNTIME_DIR"), *sig = getenv("HYPRLAND_INSTANCE_SIGNATURE");
    struct sockaddr_un a = {.sun_family = AF_UNIX};
    if (!dir || !sig || snprintf(a.sun_path, sizeof a.sun_path, "%s/hypr/%s/%s", dir, sig, name) >=
                            (int)sizeof a.sun_path) return -1;
    int fd = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
    if (fd >= 0 && connect(fd, (struct sockaddr *)&a, sizeof a)) {
        close(fd);
        fd = -1;
    }
    return fd;
}

// Ask Hyprland something, same as `hyprctl <request>`. "" on failure.
static const char *hypr_ask(const char *request) {
    static char buf[1 << 18];
    size_t used = 0;
    ssize_t got;
    int fd = hypr_open(".socket.sock");
    if (fd >= 0) {
        struct timeval limit = {.tv_usec = 500000};
        setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &limit, sizeof limit);
        if (send(fd, request, strlen(request), MSG_NOSIGNAL) > 0)
            while (used < sizeof buf - 1 && (got = read(fd, buf + used, sizeof buf - 1 - used)) > 0)
                used += got;
        close(fd);
    }
    buf[used] = 0;
    return buf;
}

// Our parent processes, nearest first: one of them is the terminal.
static int find_ancestors(int *pids) {
    int n = 0;
    for (int pid = getppid(); pid > 1 && n < ANCESTORS;) {
        char path[32], line[512];
        pids[n++] = pid;
        snprintf(path, sizeof path, "/proc/%d/stat", pid);
        FILE *f = fopen(path, "r");
        if (!f) break;
        char *end = fgets(line, sizeof line, f) ? strrchr(line, ')') : NULL;
        fclose(f);
        if (!end || sscanf(end, ") %*c %d", &pid) != 1) break;
    }
    return n;
}

typedef enum { HIDDEN, VISIBLE, LOCKED } View;

// Is our terminal on a workspace that some monitor is showing? HIDDEN if we can't tell.
static View look(const int *pids, int npids) {
    int ws[16], nws = 0, best = npids, hidden = 0, id = 0, pid;
    if (strstr(hypr_ask("locked"), "true")) return LOCKED;

    // The nearest ancestor that owns windows is the terminal. It may own several.
    for (const char *l = hypr_ask("clients"); l; l = strchr(l, '\n')) {
        l += *l == '\n';
        if (sscanf(l, "\thidden: %d", &hidden) == 1 || sscanf(l, "\tworkspace: %d", &id) == 1) continue;
        if (sscanf(l, "\tpid: %d", &pid) != 1) continue;
        int i = 0;
        while (i < npids && pids[i] != pid) i++;
        if (i == npids || i > best) continue;
        if (i < best) best = i, nws = 0;
        if (!hidden && nws < 16) ws[nws++] = id;
    }
    if (!nws) return HIDDEN;

    for (const char *l = hypr_ask("monitors"); l; l = strchr(l, '\n')) {
        l += *l == '\n';
        if (sscanf(l, "\tactive workspace: %d", &id) != 1 &&
            sscanf(l, "\tspecial workspace: %d", &id) != 1) continue;
        for (int i = 0; i < nws; i++) if (ws[i] == id) return VISIBLE;
    }
    return HIDDEN;
}

// Read pending Hyprland events. Returns 1 if one may change what is on screen, -1 on hangup.
static int hypr_events(int fd) {
    static const char *const names[] = {"workspace>>", "focusedmon>>", "activespecial>>", "activewindow>>",
                                        "movewindow>>", "moveworkspace>>", "monitorremoved>>"};
    static char line[32]; // start of the current line, kept across reads
    static size_t len;
    char buf[4096];
    int hit = 0;
    ssize_t got = read(fd, buf, sizeof buf);
    if (got <= 0) return -1;
    for (ssize_t i = 0; i < got; i++) {
        if (buf[i] != '\n') {
            if (len < sizeof line - 1) line[len++] = buf[i];
            continue;
        }
        line[len] = 0;
        len = 0;
        for (size_t k = 0; k < sizeof names / sizeof *names; k++)
            if (!strncmp(line, names[k], strlen(names[k]))) hit = 1;
    }
    return hit;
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
    int focused = 1, step = 1, pids[ANCESTORS], npids = find_ancestors(pids);
    int hypr = hypr_open(".socket2.sock"); // tells us when workspaces change
    View view = VISIBLE;
    long next = now_ms() + FRAME_MS; // when the next frame is due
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

        if (step) {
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
        }
        step = 0;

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

        // Wait for the next frame, a key or a resize. While paused there is no next frame.
        while (!quit && !resized) {
            long wait = next - now_ms();
            if (paused) wait = view == LOCKED ? LOCK_MS : -1;
            else if (wait < 0) wait = 0;
            struct pollfd p[] = {{STDIN_FILENO, POLLIN, 0}, {hypr, POLLIN, 0}}; // fd -1 is ignored
            int ready = poll(p, 2, wait);
            if (ready < 0) continue;
            if (!ready && !paused) {
                step = 1;
                next = now_ms() + FRAME_MS;
                break;
            }
            int check = !ready; // the screen was locked: look again
            if (p[1].revents) {
                int e = hypr_events(hypr);
                if (e < 0) {
                    close(hypr);
                    hypr = -1;
                }
                check |= e != 0;
            }
            if (!p[0].revents) {
                if (check && !focused) {
                    view = hypr >= 0 ? look(pids, npids) : HIDDEN;
                    paused = view != VISIBLE;
                }
                continue;
            }
            char keys[64];
            ssize_t got = read(STDIN_FILENO, keys, sizeof keys);
            if (got <= 0) quit = 1;
            int was_open = cmd_len >= 0;
            for (ssize_t i = 0; i < got; i++) {
                if (got - i >= 3 && keys[i] == 27 && keys[i + 1] == '[' &&
                    (keys[i + 2] == 'I' || keys[i + 2] == 'O')) { // focus in / out
                    focused = keys[i + 2] == 'I';
                    check = 1;
                    i += 2;
                } else on_key(keys[i], cmd, &cmd_len);
            }
            if (check) {
                view = focused ? VISIBLE : hypr >= 0 ? look(pids, npids) : HIDDEN;
                paused = view != VISIBLE;
            }
            prompt_dirty = 1;
            if (was_open && cmd_len < 0) { // prompt closed: repaint the row it covered
                printf("\033[%d;1H\033[0m\033[K", rows);
                memset(shown + (rows - 1) * cols, 0, cols);
            }
            break;
        }
    }
    free(drops);
    free(grid);
    free(shown);
    return 0;
}
