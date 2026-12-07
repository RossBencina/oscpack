@echo off
rem oscpack MinGW build script
rem builds the tests and examples into bin\ and runs the unit tests

setlocal
if not defined CXX set CXX=g++
set CXXFLAGS=-Wall -Wextra -O3 -std=c++11 -I.

if not exist bin mkdir bin

rem source groups, same dependencies as the Makefile
set COMMON=osc\OscTypes.cpp
set SEND=osc\OscOutboundPacketStream.cpp
set RECV=osc\OscReceivedElements.cpp osc\OscPrintReceivedElements.cpp
set NET=ip\IpEndpointName.cpp ip\win32\NetworkingUtils.cpp ip\win32\UdpSocket.cpp
set NETLIBS=-lws2_32 -lwinmm

%CXX% %CXXFLAGS% -o bin\OscUnitTests.exe   tests\OscUnitTests.cpp      %COMMON% %SEND% %RECV%               || goto :error
%CXX% %CXXFLAGS% -o bin\OscDump.exe        examples\OscDump.cpp        %COMMON% %RECV% %NET% %NETLIBS%     || goto :error
%CXX% %CXXFLAGS% -o bin\OscSendTests.exe   tests\OscSendTests.cpp      %COMMON% %SEND% %NET% %NETLIBS%     || goto :error
%CXX% %CXXFLAGS% -o bin\OscReceiveTest.exe tests\OscReceiveTest.cpp    %COMMON% %RECV% %NET% %NETLIBS%     || goto :error
%CXX% %CXXFLAGS% -o bin\SimpleSend.exe     examples\SimpleSend.cpp     %COMMON% %SEND% %NET% %NETLIBS%     || goto :error
%CXX% %CXXFLAGS% -o bin\SimpleReceive.exe  examples\SimpleReceive.cpp  %COMMON% %RECV% %NET% %NETLIBS%     || goto :error

echo.
bin\OscUnitTests.exe || goto :error
exit /b 0

:error
echo.
echo BUILD FAILED.
exit /b 1
