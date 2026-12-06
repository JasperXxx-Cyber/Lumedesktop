function(lume_enable_native_warnings target)
  # Lite builds are a downstream packaging variant. Preserve the upstream
  # warning policy for normal builds, but do not let pre-existing diagnostics
  # in unchanged third-party code abort the lite toolchain.
  # /utf-8 is NOT optional: sources are UTF-8 without BOM, so dropping it makes
  # MSVC decode them as the system code page and every Chinese literal turns
  # into mojibake at runtime (dynamic island text, settings labels).
  if(MSVC)
    if(LUME_LITE_BUILD)
      target_compile_options(${target} PRIVATE /W4 /utf-8)
    else()
      target_compile_options(${target} PRIVATE /W4 /WX /utf-8)
    endif()
  elseif(CMAKE_CXX_COMPILER_ID STREQUAL "GNU" OR CMAKE_CXX_COMPILER_ID MATCHES "Clang")
    if(NOT LUME_LITE_BUILD)
      target_compile_options(${target} PRIVATE -Wall -Wextra -Wpedantic -Werror)
    endif()
  endif()
endfunction()
