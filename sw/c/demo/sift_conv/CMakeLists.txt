add_executable(sift_conv main.c conv.c)
target_link_libraries(sift_conv common)
target_compile_options(sift_conv PRIVATE -O2)
