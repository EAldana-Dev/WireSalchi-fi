CC      = cc
CFLAGS  = -Wall -Wextra -std=c11 -g
LDLIBS  = -lpcap

TARGET  = salchifi
SRC     = src/main.c

all: $(TARGET)

$(TARGET): $(SRC)
	$(CC) $(CFLAGS) $(SRC) $(LDLIBS) -o $(TARGET)

clean:
	rm -f $(TARGET)

.PHONY: all clean
