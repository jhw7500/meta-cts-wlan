/*
 * factory-reset-listener
 *
 * Listens for the KEY_PROG1 press event emitted by the cts-longpress-button
 * kernel driver when the button is held for 10s or more, and runs
 * /usr/local/scripts/factory_reset.sh in the background.
 *
 * Short presses are handled entirely by the kernel driver (no userspace
 * involvement), so this daemon only reacts to the long-press trigger.
 */

#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <fcntl.h>
#include <errno.h>
#include <dirent.h>
#include <signal.h>
#include <sys/ioctl.h>
#include <sys/wait.h>
#include <linux/input.h>

#define TARGET_CODE         KEY_PROG1
#define SCRIPT_PATH         "/usr/local/scripts/factory_reset.sh"
#define INPUT_DIR           "/dev/input"
#define DEVICE_NAME_HINT    "cts-longpress-button"
#define SCAN_RETRIES        30
#define SCAN_INTERVAL       1

static int find_device(void)
{
	DIR *d = opendir(INPUT_DIR);
	if (!d) {
		fprintf(stderr,
			"factory-reset-listener: opendir(%s): %s\n",
			INPUT_DIR, strerror(errno));
		return -1;
	}

	struct dirent *ent;
	int fd = -1;
	char path[512];
	char name[256];

	while ((ent = readdir(d)) != NULL) {
		if (strncmp(ent->d_name, "event", 5) != 0)
			continue;

		snprintf(path, sizeof(path), "%s/%s", INPUT_DIR, ent->d_name);
		int try_fd = open(path, O_RDONLY);
		if (try_fd < 0)
			continue;

		memset(name, 0, sizeof(name));
		if (ioctl(try_fd, EVIOCGNAME(sizeof(name) - 1), name) < 0) {
			close(try_fd);
			continue;
		}

		if (strstr(name, DEVICE_NAME_HINT)) {
			fprintf(stderr,
				"factory-reset-listener: using %s (%s)\n",
				path, name);
			fd = try_fd;
			break;
		}
		close(try_fd);
	}
	closedir(d);
	return fd;
}

static void run_script(void)
{
	pid_t pid = fork();
	if (pid == 0) {
		char *argv[] = { (char *)SCRIPT_PATH, NULL };
		char *envp[] = {
			"HOME=/",
			"PATH=/sbin:/bin:/usr/sbin:/usr/bin:/usr/local/bin:/usr/local/sbin",
			NULL
		};
		execve(SCRIPT_PATH, argv, envp);
		fprintf(stderr,
			"factory-reset-listener: exec(%s) failed: %s\n",
			SCRIPT_PATH, strerror(errno));
		_exit(127);
	} else if (pid > 0) {
		fprintf(stderr,
			"factory-reset-listener: spawned %s (pid=%d)\n",
			SCRIPT_PATH, (int)pid);
	} else {
		fprintf(stderr,
			"factory-reset-listener: fork: %s\n",
			strerror(errno));
	}
}

static void reap_zombies(int sig)
{
	(void)sig;
	while (waitpid(-1, NULL, WNOHANG) > 0)
		;
}

int main(void)
{
	struct sigaction sa = {
		.sa_handler = reap_zombies,
		.sa_flags   = SA_RESTART | SA_NOCLDSTOP,
	};
	sigemptyset(&sa.sa_mask);
	sigaction(SIGCHLD, &sa, NULL);

	setvbuf(stderr, NULL, _IOLBF, 0);

	int fd = -1;
	for (int retry = 0; retry < SCAN_RETRIES && fd < 0; retry++) {
		fd = find_device();
		if (fd < 0) {
			fprintf(stderr,
				"factory-reset-listener: device not ready (retry %d)\n",
				retry + 1);
			sleep(SCAN_INTERVAL);
		}
	}
	if (fd < 0) {
		fprintf(stderr,
			"factory-reset-listener: %s device not found, exit\n",
			DEVICE_NAME_HINT);
		return 1;
	}

	fprintf(stderr,
		"factory-reset-listener: ready (target=%s)\n",
		SCRIPT_PATH);

	struct input_event ev;
	while (1) {
		ssize_t n = read(fd, &ev, sizeof(ev));
		if (n < 0) {
			if (errno == EINTR)
				continue;
			fprintf(stderr,
				"factory-reset-listener: read: %s\n",
				strerror(errno));
			break;
		}
		if (n != (ssize_t)sizeof(ev))
			continue;
		if (ev.type != EV_KEY)
			continue;
		if (ev.code != TARGET_CODE)
			continue;
		if (ev.value != 1)  /* trigger only on press */
			continue;

		fprintf(stderr,
			"factory-reset-listener: long-press trigger -> %s\n",
			SCRIPT_PATH);

		if (access(SCRIPT_PATH, X_OK) == 0) {
			run_script();
		} else {
			fprintf(stderr,
				"factory-reset-listener: %s not executable (%s)\n",
				SCRIPT_PATH, strerror(errno));
		}
	}

	close(fd);
	return 0;
}
