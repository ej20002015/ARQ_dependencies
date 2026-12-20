# Defines variables for using buf

get_filename_component(BUF_CMAKE_DIR "${CMAKE_CURRENT_LIST_DIR}" REALPATH)
get_filename_component(BUF_PACKAGE_ROOT "${BUF_CMAKE_DIR}/.." REALPATH)

if(WIN32)
    set(BUF_EXECUTABLE ${BUF_PACKAGE_ROOT}/buf/buf.exe)
else()
    set(BUF_EXECUTABLE ${BUF_PACKAGE_ROOT}/buf/buf)
endif()
