# ==============================================================================
# Cesium Native CoreDevice Engine Makefile
# Standalone, WDA-Free iOS Mirroring and HID Injection Daemon for Linux & macOS
# ==============================================================================

UNAME := $(shell uname)

CC ?= gcc
CFLAGS += -Wall -Wextra -O2 -Icore -Isrc

ifeq ($(UNAME),Darwin)
  IMD_PREFIX ?= /opt/homebrew
  OPENSSL    ?= /opt/homebrew/opt/openssl@3
  CFLAGS  += -I$(IMD_PREFIX)/include -I$(OPENSSL)/include -DHAVE_LIBPLIST_2_3
  LDFLAGS += -L$(IMD_PREFIX)/lib -limobiledevice-1.0 -lplist-2.0
  LDFLAGS += -L$(OPENSSL)/lib -lssl -lcrypto -lz
else
  # Linux: Fedora, RHEL, Ubuntu, Debian, LANforge, Arch
  PKG_CFLAGS := $(shell pkg-config --cflags libimobiledevice-1.0 libplist-2.0 openssl zlib 2>/dev/null)
  PKG_LIBS   := $(shell pkg-config --libs libimobiledevice-1.0 libplist-2.0 openssl zlib 2>/dev/null)
  ifneq ($(PKG_LIBS),)
    CFLAGS  += $(PKG_CFLAGS)
    LDFLAGS += $(PKG_LIBS) -lpthread
  else
    CFLAGS  += -I/usr/include
    LDFLAGS += -L/usr/lib64 -L/usr/lib -limobiledevice-1.0 -lplist-2.0 -lssl -lcrypto -lz -lpthread
  endif

  # Detect libplist 2.3+ (which requires 4-argument plist_from_memory)
  LIBPLIST_GE_2_3 := $(shell pkg-config --atleast-version=2.3.0 libplist-2.0 2>/dev/null && echo 1 || echo 0)
  ifeq ($(LIBPLIST_GE_2_3),1)
    CFLAGS += -DHAVE_LIBPLIST_2_3
  endif
endif

ifeq ($(OS),Windows_NT)
  LDFLAGS += -lws2_32
else ifneq (,$(findstring NT,$(UNAME)))
  LDFLAGS += -lws2_32
endif

CORE_SRC := core/rp_xpc.c core/rp_http2.c core/rp_remotexpc.c \
            core/rp_coredevice.c core/rp_media_offer.c \
            core/rp_rtp.c core/rp_rtp_assembler.c core/rp_rtcp.c

ENGINE_SRC := src/cdhost.c src/api_server.c src/media.c src/ddi.c \
              src/imd.c src/tunio.c src/tls_openssl.c

BIN_DIR ?= ../bin
TARGET  := $(BIN_DIR)/cesium-engine

all: $(TARGET)

$(TARGET): $(ENGINE_SRC) $(CORE_SRC)
	@mkdir -p $(BIN_DIR)
	@echo "🔨 Building Cesium CoreDevice Engine -> $@"
	$(CC) $(CFLAGS) -o $@ $(ENGINE_SRC) $(CORE_SRC) $(LDFLAGS)
	@echo "✅ Cesium CoreDevice Engine built successfully!"

clean:
	rm -f $(TARGET)

.PHONY: all clean
