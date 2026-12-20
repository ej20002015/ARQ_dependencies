# creates:
#  - Imported targets: redis++::redis++ (depends on hiredis::hiredis)
#                      hiredis::hiredis (Static C library + WS2_32)
#  - Helper function:  redispp_setup_runtime(target)

cmake_minimum_required(VERSION 3.15)
message(STATUS "Using custom redis-plus-plus module from package")

# --- 1. Define package paths ---
get_filename_component(REDISPP_CMAKE_DIR "${CMAKE_CURRENT_LIST_DIR}" REALPATH)
get_filename_component(REDISPP_PACKAGE_ROOT "${REDISPP_CMAKE_DIR}/.." REALPATH)

set(REDISPP_INCLUDE_DIR      "${REDISPP_PACKAGE_ROOT}/include")
set(REDISPP_DEBUG_LIB_DIR    "${REDISPP_PACKAGE_ROOT}/debug/lib")
set(REDISPP_RELEASE_LIB_DIR  "${REDISPP_PACKAGE_ROOT}/release/lib")

# --- 2. Create the IMPORTED targets (STATIC) ---
# C library target (hiredis)
if(NOT TARGET hiredis::hiredis)
    add_library(hiredis::hiredis STATIC IMPORTED GLOBAL)
endif()

# C++ library target (redis-plus-plus)
if(NOT TARGET redis++::redis++)
    add_library(redis++::redis++ STATIC IMPORTED GLOBAL)
    
    # Define the dependency: C++ lib links against C lib
    set_target_properties(redis++::redis++ PROPERTIES
        INTERFACE_LINK_LIBRARIES hiredis::hiredis
    )
endif()


# --- 3. Set platform-specific properties ---
if(WIN32)
    # --- Properties for C Target (hiredis::hiredis) ---
    set_target_properties(hiredis::hiredis PROPERTIES
        INTERFACE_INCLUDE_DIRECTORIES "${REDISPP_INCLUDE_DIR}"
        IMPORTED_LOCATION_DEBUG          "${REDISPP_DEBUG_LIB_DIR}/hiredisd.lib"
        IMPORTED_LOCATION_RELEASE        "${REDISPP_RELEASE_LIB_DIR}/hiredis.lib"
        IMPORTED_LOCATION_RELWITHDEBINFO "${REDISPP_RELEASE_LIB_DIR}/hiredis.lib"
        IMPORTED_LOCATION_MINSIZEREL     "${REDISPP_RELEASE_LIB_DIR}/hiredis.lib"
        # hiredis requires the Windows Socket API to function
        INTERFACE_LINK_LIBRARIES "Ws2_32" 
    )

    # --- Properties for C++ Target (redis++::redis++) ---
    set_target_properties(redis++::redis++ PROPERTIES
        INTERFACE_INCLUDE_DIRECTORIES "${REDISPP_INCLUDE_DIR}"
        IMPORTED_LOCATION_DEBUG          "${REDISPP_DEBUG_LIB_DIR}/redis++_static.lib"
        IMPORTED_LOCATION_RELEASE        "${REDISPP_RELEASE_LIB_DIR}/redis++_static.lib"
        IMPORTED_LOCATION_RELWITHDEBINFO "${REDISPP_RELEASE_LIB_DIR}/redis++_static.lib"
        IMPORTED_LOCATION_MINSIZEREL     "${REDISPP_RELEASE_LIB_DIR}/redis++_static.lib"
    )
else() # Linux/Unix (assuming .a static libraries)
    # --- Properties for C Target (hiredis::hiredis) ---
    set_target_properties(hiredis::hiredis PROPERTIES
        INTERFACE_INCLUDE_DIRECTORIES "${REDISPP_INCLUDE_DIR}"
        IMPORTED_LOCATION_DEBUG          "${REDISPP_DEBUG_LIB_DIR}/libhiredisd.a"
        IMPORTED_LOCATION_RELEASE        "${REDISPP_RELEASE_LIB_DIR}/libhiredis.a"
        IMPORTED_LOCATION_RELWITHDEBINFO "${REDISPP_RELEASE_LIB_DIR}/libhiredis.a"
        IMPORTED_LOCATION_MINSIZEREL     "${REDISPP_RELEASE_LIB_DIR}/libhiredis.a"
    )

    # --- Properties for C++ Target (redis++::redis++) ---
    set_target_properties(redis++::redis++ PROPERTIES
        INTERFACE_INCLUDE_DIRECTORIES "${REDISPP_INCLUDE_DIR}"
        IMPORTED_LOCATION_DEBUG          "${REDISPP_DEBUG_LIB_DIR}/libredis++.a"
        IMPORTED_LOCATION_RELEASE        "${REDISPP_RELEASE_LIB_DIR}/libredis++.a"
        IMPORTED_LOCATION_RELWITHDEBINFO "${REDISPP_RELEASE_LIB_DIR}/libredis++.a"
        IMPORTED_LOCATION_MINSIZEREL     "${REDISPP_RELEASE_LIB_DIR}/libredis++.a"
        INTERFACE_LINK_LIBRARIES "hiredis::hiredis;pthread"
    )
endif()
