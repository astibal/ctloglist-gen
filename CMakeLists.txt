cmake_minimum_required(VERSION 3.14)
project(ctloglist_gen LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

find_package(OpenSSL REQUIRED COMPONENTS Crypto)
find_package(CURL REQUIRED)
find_package(nlohmann_json 3.0 REQUIRED)

add_executable(ctloglist src/ctloglist.cpp)
target_link_libraries(ctloglist PRIVATE
    OpenSSL::Crypto
    CURL::libcurl
    nlohmann_json::nlohmann_json)
target_compile_options(ctloglist PRIVATE -Wall -Wextra -Wpedantic)

include(CTest)
if(BUILD_TESTING)
    add_test(NAME ctloglist_end_to_end
        COMMAND sh ${CMAKE_CURRENT_SOURCE_DIR}/test.sh $<TARGET_FILE:ctloglist>)
endif()

install(TARGETS ctloglist DESTINATION bin)
install(FILES ctloglist-signing-key.pem DESTINATION share/ctloglist-gen)
