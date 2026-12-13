add_executable(my_first main.c)
target_link_libraries(my_first common)
target_compile_options(my_first PRIVATE -O2)
