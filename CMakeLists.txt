cmake_minimum_required(VERSION 3.10)
project(oscpack VERSION 1.1.0 LANGUAGES CXX)

option(OSCPACK_BUILD_TESTS "Build oscpack test programs" ON)
option(OSCPACK_BUILD_EXAMPLES "Build oscpack example programs" ON)

if(MSVC)
    add_compile_options(/W4)
else()
    add_compile_options(-Wall -Wextra -Wno-long-long -pedantic)
endif()

# separate versions of NetworkingUtils.cpp and UdpSocket.cpp are provided for Win32 and POSIX
# the IpSystemTypePath selects the correct ones based on the current platform

if(WIN32)
    set(IpSystemTypePath ip/win32)
else()
    set(IpSystemTypePath ip/posix)
endif()

add_library(oscpack

ip/IpEndpointName.h
ip/IpEndpointName.cpp

ip/NetworkingUtils.h
${IpSystemTypePath}/NetworkingUtils.cpp

ip/UdpSocket.h
${IpSystemTypePath}/UdpSocket.cpp

ip/PacketListener.h
ip/TimerListener.h

osc/OscTypes.h
osc/OscTypes.cpp 
osc/OscHostEndianness.h
osc/OscException.h
osc/OscPacketListener.h
osc/MessageMappingOscPacketListener.h
osc/OscReceivedElements.h
osc/OscReceivedElements.cpp
osc/OscPrintReceivedElements.h
osc/OscPrintReceivedElements.cpp
osc/OscOutboundPacketStream.h
osc/OscOutboundPacketStream.cpp

)
add_library(oscpack::oscpack ALIAS oscpack)

target_include_directories(oscpack PUBLIC
    $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}>
    $<INSTALL_INTERFACE:include/oscpack>
)

target_compile_features(oscpack PUBLIC cxx_std_11)

if(WIN32)
    target_link_libraries(oscpack PUBLIC Ws2_32 winmm)
else()
    set(THREADS_PREFER_PTHREAD_FLAG ON)
    find_package(Threads REQUIRED)
    target_link_libraries(oscpack PUBLIC Threads::Threads)
endif()


if(OSCPACK_BUILD_TESTS)

add_executable(OscUnitTests tests/OscUnitTests.cpp)
target_link_libraries(OscUnitTests PRIVATE oscpack)

add_executable(OscSendTests tests/OscSendTests.cpp)
target_link_libraries(OscSendTests PRIVATE oscpack)

add_executable(OscReceiveTest tests/OscReceiveTest.cpp)
target_link_libraries(OscReceiveTest PRIVATE oscpack)

endif()

if(OSCPACK_BUILD_EXAMPLES)

add_executable(OscDump examples/OscDump.cpp)
target_link_libraries(OscDump PRIVATE oscpack)

add_executable(SimpleReceive examples/SimpleReceive.cpp)
target_link_libraries(SimpleReceive PRIVATE oscpack)

add_executable(SimpleSend examples/SimpleSend.cpp)
target_link_libraries(SimpleSend PRIVATE oscpack)

endif()


install(TARGETS oscpack
    ARCHIVE DESTINATION lib
    LIBRARY DESTINATION lib
    RUNTIME DESTINATION bin
)
install(DIRECTORY ip osc
    DESTINATION include/oscpack
    FILES_MATCHING PATTERN "*.h"
)
