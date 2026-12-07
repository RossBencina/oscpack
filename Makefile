# oscpack makefile

# the source code auto-detects endianess for most systems
# (see osc/OscHostEndianness.h). to override detection,
# set ENDIANESS to either OSC_HOST_BIG_ENDIAN or OSC_HOST_LITTLE_ENDIAN
# e.g.: make ENDIANESS=OSC_HOST_LITTLE_ENDIAN

ENDIANESS :=

UNAME := $(shell uname)

INCLUDES := -I.
COPTS  := -Wall -Wextra -O3 -std=c++11
CDEBUG := -Wall -Wextra -g -std=c++11
CXXFLAGS := $(COPTS) $(INCLUDES) $(ENDIANESS:%=-D%) -MMD -MP

BINDIR := bin
PREFIX ?= /usr/local
INSTALL ?= install -c

# pthread is required for the POSIX UdpSocket listener thread.
# on macOS it lives in libSystem, on Linux it needs explicit linking
# (glibc < 2.34)
ifneq ($(UNAME), Darwin)
LDLIBS += -pthread
endif

#Name definitions
UNITTESTS := $(BINDIR)/OscUnitTests
SENDTESTS := $(BINDIR)/OscSendTests
RECEIVETEST := $(BINDIR)/OscReceiveTest
SIMPLESEND := $(BINDIR)/SimpleSend
SIMPLERECEIVE := $(BINDIR)/SimpleReceive
DUMP := $(BINDIR)/OscDump

INCLUDEDIR := oscpack
LIBNAME := liboscpack
LIBSONAME := $(LIBNAME).so
LIBFILENAME := $(LIBSONAME).1.1.0

# Common source groups

RECEIVESOURCES := osc/OscReceivedElements.cpp osc/OscPrintReceivedElements.cpp
SENDSOURCES := osc/OscOutboundPacketStream.cpp
NETSOURCES := ip/posix/UdpSocket.cpp ip/IpEndpointName.cpp ip/posix/NetworkingUtils.cpp
COMMONSOURCES := osc/OscTypes.cpp

RECEIVEOBJECTS := $(RECEIVESOURCES:.cpp=.o)
SENDOBJECTS := $(SENDSOURCES:.cpp=.o)
NETOBJECTS := $(NETSOURCES:.cpp=.o)
COMMONOBJECTS := $(COMMONSOURCES:.cpp=.o)

# Test source

UNITTESTSOURCES := tests/OscUnitTests.cpp
UNITTESTOBJECTS := $(UNITTESTSOURCES:.cpp=.o)

SENDTESTSSOURCES := tests/OscSendTests.cpp
SENDTESTSOBJECTS := $(SENDTESTSSOURCES:.cpp=.o)

RECEIVETESTSOURCES := tests/OscReceiveTest.cpp
RECEIVETESTOBJECTS := $(RECEIVETESTSOURCES:.cpp=.o)

# Example source

SIMPLESENDSOURCES := examples/SimpleSend.cpp
SIMPLESENDOBJECTS := $(SIMPLESENDSOURCES:.cpp=.o)

SIMPLERECEIVESOURCES := examples/SimpleReceive.cpp
SIMPLERECEIVEOBJECTS := $(SIMPLERECEIVESOURCES:.cpp=.o)

DUMPSOURCES := examples/OscDump.cpp
DUMPOBJECTS := $(DUMPSOURCES:.cpp=.o)

#Library objects

LIBOBJECTS := $(COMMONOBJECTS) $(SENDOBJECTS) $(RECEIVEOBJECTS) $(NETOBJECTS)

ALLOBJECTS := $(LIBOBJECTS) $(UNITTESTOBJECTS) $(SENDTESTSOBJECTS) \
	$(RECEIVETESTOBJECTS) $(SIMPLESENDOBJECTS) $(SIMPLERECEIVEOBJECTS) \
	$(DUMPOBJECTS)

.PHONY: all unittests sendtests receivetest simplesend simplereceive dump lib clean install install-local

all: unittests sendtests receivetest simplesend simplereceive dump

unittests : $(UNITTESTS)
sendtests: $(SENDTESTS)
receivetest : $(RECEIVETEST)
simplesend : $(SIMPLESEND)
simplereceive : $(SIMPLERECEIVE)
dump : $(DUMP)

# Build rule and common dependencies for all programs
# | specifies an order-only dependency so changes to bin dir modified date don't trigger recompile
$(UNITTESTS) $(SENDTESTS) $(RECEIVETEST) $(SIMPLESEND) $(SIMPLERECEIVE) $(DUMP) : $(COMMONOBJECTS) | $(BINDIR)
	$(CXX) $(CXXFLAGS) $(LDFLAGS) -o $@ $^ $(LDLIBS)

# Additional dependencies for each program (make accumulates dependencies from multiple declarations)
$(UNITTESTS) : $(UNITTESTOBJECTS) $(SENDOBJECTS) $(RECEIVEOBJECTS)
$(SENDTESTS) : $(SENDTESTSOBJECTS) $(SENDOBJECTS) $(NETOBJECTS)
$(RECEIVETEST) : $(RECEIVETESTOBJECTS) $(RECEIVEOBJECTS) $(NETOBJECTS)
$(SIMPLESEND) : $(SIMPLESENDOBJECTS) $(SENDOBJECTS) $(NETOBJECTS)
$(SIMPLERECEIVE) : $(SIMPLERECEIVEOBJECTS) $(RECEIVEOBJECTS) $(NETOBJECTS)
$(DUMP) : $(DUMPOBJECTS) $(RECEIVEOBJECTS) $(NETOBJECTS)

$(BINDIR):
	mkdir -p $@

clean:
	rm -rf $(BINDIR) $(ALLOBJECTS) $(ALLOBJECTS:.o=.d) $(LIBFILENAME) $(LIBSONAME) include lib oscpack 2>/dev/null || true

$(LIBFILENAME): $(LIBOBJECTS)
ifeq ($(UNAME), Darwin)
	#Mac OS X case
	$(CXX) -dynamiclib -Wl,-install_name,$(LIBSONAME) -o $(LIBFILENAME) $(LIBOBJECTS)
else
	#GNU/Linux case
	$(CXX) -shared -Wl,-soname,$(LIBSONAME) -o $(LIBFILENAME) $(LIBOBJECTS) $(LDLIBS)
endif

lib: $(LIBFILENAME)

#Installs the library on a system global location
install: $(LIBFILENAME)
	@$(INSTALL) -d $(DESTDIR)$(PREFIX)/lib
	@$(INSTALL) -m 755 $(LIBFILENAME) $(DESTDIR)$(PREFIX)/lib/$(LIBFILENAME)
	@ln -s -f $(LIBFILENAME) $(DESTDIR)$(PREFIX)/lib/$(LIBSONAME)
	@$(INSTALL) -d $(DESTDIR)$(PREFIX)/include/oscpack/ip $(DESTDIR)$(PREFIX)/include/oscpack/osc
	@$(INSTALL) -m 644 ip/*.h $(DESTDIR)$(PREFIX)/include/oscpack/ip
	@$(INSTALL) -m 644 osc/*.h $(DESTDIR)$(PREFIX)/include/oscpack/osc
	@echo "SUCCESS! oscpack has been installed in $(DESTDIR)$(PREFIX)/lib and $(DESTDIR)$(PREFIX)/include/oscpack/"
ifneq ($(UNAME), Darwin)
	@echo "now doing ldconfig..."
	-@ldconfig
endif

#Installs the include/lib structure locally
install-local: $(LIBFILENAME)
	@echo ""
	@echo " Installing in local directory <$(INCLUDEDIR)>"
	@echo "   > Creating symbolic link"
	@ln -s $(LIBFILENAME) $(LIBSONAME)
	@echo "   > Creating directories"
	@mkdir -p oscpack/lib
	@mkdir -p oscpack/include/ip
	@mkdir -p oscpack/include/osc
	@echo "   > Copying files"
	@mv $(LIBFILENAME) $(LIBSONAME) oscpack/lib
	@cp ip/*.h oscpack/include/ip
	@cp osc/*.h oscpack/include/osc
	@echo ""
	@echo "   > Success!"

# auto-generated header dependencies
-include $(ALLOBJECTS:.o=.d)
