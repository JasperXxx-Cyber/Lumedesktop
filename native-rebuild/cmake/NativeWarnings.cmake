function(lume_enable_native_warnings target)
  # Lite builds are a downstream packaging variant. Preserve the upstream
  # warning policy for normal builds, but do not let pre-existing diagnostics
  # in unchanged third-party code abort the lite toolchain.
  if(LUME_LITE_BUILD)
    return()
  endif()
  if(MSVC)
    target_compile_options(${target} PRIVATE /W4 /WX /utf-8)
  elseif(CMAKE_CXX_COMPILER_ID STREQUAL "GNU" OR CMAKE_CXX_COMPILER_ID MATCHES "Clang")
    target_compile_options(${target} PRIVATE -Wall -Wextra -Wpedantic -Werror)
  endif()
endfunction()
