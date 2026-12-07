set(proj assimp)

set(${proj}_DEPENDS "")

ExternalProject_Include_Dependencies(${proj} PROJECT_VAR proj)

set(ASSIMP_DIR "" CACHE PATH "Path to pre-built assimp install prefix (optional)")
set(ASSIMP_SOURCE_DIR "" CACHE PATH "Path to local assimp source directory (optional)")

if(ASSIMP_DIR AND (EXISTS "${ASSIMP_DIR}/lib" OR EXISTS "${ASSIMP_DIR}/lib64"))
  message(STATUS "[SlicerROS2 SuperBuild] Using pre-built assimp: ${ASSIMP_DIR}")
  ExternalProject_Add_Empty(${proj} DEPENDS ${${proj}_DEPENDS})
else()
  ExternalProject_SetIfNotDefined(
    ${SUPERBUILD_TOPLEVEL_PROJECT}_${proj}_GIT_REPOSITORY
    "https://github.com/assimp/assimp.git"
    QUIET
  )
  ExternalProject_SetIfNotDefined(
    ${SUPERBUILD_TOPLEVEL_PROJECT}_${proj}_GIT_TAG
    "v5.4.3"
    QUIET
  )

  if(ASSIMP_SOURCE_DIR AND EXISTS "${ASSIMP_SOURCE_DIR}/CMakeLists.txt")
    set(_assimp_download_args SOURCE_DIR "${ASSIMP_SOURCE_DIR}")
  else()
    set(_assimp_download_args
      GIT_REPOSITORY "${${SUPERBUILD_TOPLEVEL_PROJECT}_${proj}_GIT_REPOSITORY}"
      GIT_TAG "${${SUPERBUILD_TOPLEVEL_PROJECT}_${proj}_GIT_TAG}"
      SOURCE_DIR "${CMAKE_BINARY_DIR}/assimp"
    )
  endif()

  set(_assimp_bin_dir "${CMAKE_BINARY_DIR}/assimp-build")
  set(_assimp_install_dir "${CMAKE_BINARY_DIR}/assimp-install")

  include(ProcessorCount)
  ProcessorCount(_ncores)
  if(_ncores EQUAL 0)
    set(_ncores 4)
  endif()

  get_property(_is_multi_config GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
  if(_is_multi_config)
    set(_assimp_config "$<CONFIG>")
  elseif(CMAKE_BUILD_TYPE)
    set(_assimp_config "${CMAKE_BUILD_TYPE}")
  else()
    set(_assimp_config "Release")
  endif()

  ExternalProject_Add(${proj}
    ${${proj}_EP_ARGS}
    ${_assimp_download_args}
    BINARY_DIR "${_assimp_bin_dir}"
    INSTALL_DIR "${_assimp_install_dir}"
    BUILD_COMMAND ${CMAKE_COMMAND} --build <BINARY_DIR> --config ${_assimp_config} --parallel ${_ncores}
    INSTALL_COMMAND ${CMAKE_COMMAND} --install <BINARY_DIR> --config ${_assimp_config}
    CMAKE_CACHE_ARGS
      -DCMAKE_INSTALL_PREFIX:PATH=${_assimp_install_dir}
      -DCMAKE_INSTALL_LIBDIR:STRING=lib
      -DCMAKE_BUILD_TYPE:STRING=${_assimp_config}
      -DBUILD_SHARED_LIBS:BOOL=OFF
      -DCMAKE_POSITION_INDEPENDENT_CODE:BOOL=ON
      -DASSIMP_BUILD_TESTS:BOOL=OFF
      -DASSIMP_BUILD_ASSIMP_TOOLS:BOOL=OFF
      -DASSIMP_BUILD_DOCS:BOOL=OFF
      -DASSIMP_INSTALL_PDB:BOOL=OFF
      -DASSIMP_INJECT_DEBUG_POSTFIX:BOOL=OFF
      -DASSIMP_NO_EXPORT:BOOL=ON
      -DASSIMP_BUILD_ZLIB:BOOL=ON
      -DASSIMP_WARNINGS_AS_ERRORS:BOOL=OFF
    DEPENDS
      ${${proj}_DEPENDS}
  )

  set(ASSIMP_DIR "${_assimp_install_dir}")
endif()

mark_as_superbuild(ASSIMP_DIR:PATH)
