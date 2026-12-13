add_executable(img_bench main.c)
target_link_libraries(img_bench common)
target_compile_options(img_bench PRIVATE -O2)
