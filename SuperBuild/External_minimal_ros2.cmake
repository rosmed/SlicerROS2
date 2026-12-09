set(proj minimal_ros2)

set(${proj}_DEPENDS "")

ExternalProject_Include_Dependencies(${proj} PROJECT_VAR proj)

# Allow passing a pre-built minimal_ros2 install prefix for faster local iteration
set(MINIMAL_ROS_DIR "" CACHE PATH "Path to pre-built minimal_ros2 install prefix (optional)")
set(MINIMAL_ROS_SOURCE_DIR "" CACHE PATH "Path to local minimal_ros2 source directory (optional)")
set(MINIMAL_ROS_VENV_DIR "" CACHE PATH "Path to minimal_ros2 Python venv directory (optional)")

if(MINIMAL_ROS_DIR AND EXISTS "${MINIMAL_ROS_DIR}/share")
  message(STATUS "[SlicerROS2 SuperBuild] Using pre-built minimal_ros2: ${MINIMAL_ROS_DIR}")
  if(NOT MINIMAL_ROS_VENV_DIR)
    # Try to locate matching .venv next to the pre-built install prefix
    foreach(_cand
      "${MINIMAL_ROS_SOURCE_DIR}/.venv"
      "${MINIMAL_ROS_DIR}/../minimal_ros2-prefix/src/minimal_ros2/.venv"
      "${MINIMAL_ROS_DIR}/../mros/.venv"
      "${MINIMAL_ROS_DIR}/../.venv"
    )
      if(EXISTS "${_cand}")
        get_filename_component(MINIMAL_ROS_VENV_DIR "${_cand}" ABSOLUTE)
        break()
      endif()
    endforeach()
  endif()
  ExternalProject_Add_Empty(${proj} DEPENDS ${${proj}_DEPENDS})
else()
  ExternalProject_SetIfNotDefined(
    ${SUPERBUILD_TOPLEVEL_PROJECT}_${proj}_GIT_REPOSITORY
    "https://github.com/rosmed/minimal_ros2.git"
    QUIET
  )
  ExternalProject_SetIfNotDefined(
    ${SUPERBUILD_TOPLEVEL_PROJECT}_${proj}_GIT_TAG
    "main"
    QUIET
  )

  # Keep paths short to avoid Windows MAX_PATH issues
  if(MINIMAL_ROS_SOURCE_DIR AND EXISTS "${MINIMAL_ROS_SOURCE_DIR}/CMakeLists.txt")
    set(_mros_download_args SOURCE_DIR "${MINIMAL_ROS_SOURCE_DIR}")
    set(_mros_src_dir "${MINIMAL_ROS_SOURCE_DIR}")
  else()
    set(_mros_src_dir "${CMAKE_BINARY_DIR}/mros")
    set(_mros_download_args
      GIT_REPOSITORY "${${SUPERBUILD_TOPLEVEL_PROJECT}_${proj}_GIT_REPOSITORY}"
      GIT_TAG "${${SUPERBUILD_TOPLEVEL_PROJECT}_${proj}_GIT_TAG}"
      SOURCE_DIR "${_mros_src_dir}"
    )
  endif()

  set(_mros_bin_dir "${CMAKE_BINARY_DIR}/mros-build")
  set(_mros_install_dir "${CMAKE_BINARY_DIR}/mros-install")

  # Prefer Slicer's bundled Python interpreter so rclpy ABI matches Slicer
  set(_mros_python "${PYTHON_EXECUTABLE}")
  if(NOT _mros_python OR NOT EXISTS "${_mros_python}")
    if(Slicer_DIR AND EXISTS "${Slicer_DIR}/../python-install/bin/python3")
      get_filename_component(_mros_python "${Slicer_DIR}/../python-install/bin/python3" ABSOLUTE)
    elseif(Slicer_DIR AND EXISTS "${Slicer_DIR}/../python-install/bin/PythonSlicer.exe")
      get_filename_component(_mros_python "${Slicer_DIR}/../python-install/bin/PythonSlicer.exe" ABSOLUTE)
    elseif(Python3_EXECUTABLE)
      set(_mros_python "${Python3_EXECUTABLE}")
    endif()
  endif()

  include(ProcessorCount)
  if(DEFINED ENV{CMAKE_BUILD_PARALLEL_LEVEL} AND NOT "$ENV{CMAKE_BUILD_PARALLEL_LEVEL}" STREQUAL "")
    set(_ncores "$ENV{CMAKE_BUILD_PARALLEL_LEVEL}")
  else()
    ProcessorCount(_ncores)
    if(_ncores EQUAL 0)
      set(_ncores 4)
    endif()
  endif()

  get_property(_is_multi_config GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
  if(_is_multi_config)
    set(_mros_config "$<CONFIG>")
  elseif(CMAKE_BUILD_TYPE)
    set(_mros_config "${CMAKE_BUILD_TYPE}")
  else()
    set(_mros_config "Release")
  endif()

  # On Linux, Slicer's bundled Python executable relies on PythonSlicer's
  # launcher to set LD_LIBRARY_PATH to Slicer's libpython. Virtual environments
  # created from PythonSlicer symlink directly to the underlying python binary,
  # so prepend Slicer's Python library directory during the minimal_ros2 build
  # to avoid loading an incompatible system libpython (and do not prepend
  # Slicer's OpenSSL dir, which would conflict with system git/libk5crypto).
  set(_mros_build_env_prefix)
  if(UNIX AND NOT APPLE AND PYTHON_LIBRARY)
    get_filename_component(_py_lib_dir "${PYTHON_LIBRARY}" DIRECTORY)
    if(IS_DIRECTORY "${_py_lib_dir}")
      set(_mros_build_env_prefix
        ${CMAKE_COMMAND} -E env --modify "LD_LIBRARY_PATH=path_list_prepend:${_py_lib_dir}" --
      )
    endif()
  endif()

  # On Windows, the _ssl module of Slicer's bundled Python depends on Slicer's
  # OpenSSL DLLs, which Python >= 3.8 does not look up in PATH. Slicer's Python
  # registers the directories listed in the LibraryPaths environment variable
  # as DLL directories at startup (see slicer_dll_directories.py), which the
  # PythonSlicer launcher sets, but the virtual environment created from it for
  # the minimal_ros2 build does not. Without it, pip fails with "SSL module is
  # not available". If Slicer's Python has the OpenSSL DLLs next to _ssl
  # (python-cmake-buildsystem COPY_OpenSSL_DLLS option), this is not needed
  # but harmless.
  if(WIN32 AND OPENSSL_INCLUDE_DIR)
    get_filename_component(_openssl_dll_dir "${OPENSSL_INCLUDE_DIR}/../bin" ABSOLUTE)
    if(IS_DIRECTORY "${_openssl_dll_dir}")
      set(_mros_build_env_prefix
        ${CMAKE_COMMAND} -E env --modify "LibraryPaths=path_list_prepend:${_openssl_dll_dir}" --
      )
    endif()
  endif()

  ExternalProject_Add(${proj}
    ${${proj}_EP_ARGS}
    ${_mros_download_args}
    BINARY_DIR "${_mros_bin_dir}"
    INSTALL_DIR "${_mros_install_dir}"
    BUILD_COMMAND ${_mros_build_env_prefix} ${CMAKE_COMMAND} --build <BINARY_DIR> --config ${_mros_config} --parallel ${_ncores}
    INSTALL_COMMAND ""
    CMAKE_CACHE_ARGS
      -DCMAKE_INSTALL_PREFIX:PATH=${_mros_install_dir}
      -DCMAKE_BUILD_TYPE:STRING=${_mros_config}
      -DPython3_EXECUTABLE:FILEPATH=${_mros_python}
      -DFETCH_SOURCES:BOOL=ON
      -DBUILD_TESTING:BOOL=OFF
    DEPENDS
      ${${proj}_DEPENDS}
  )

  set(MINIMAL_ROS_DIR "${_mros_install_dir}")
  set(MINIMAL_ROS_VENV_DIR "${_mros_src_dir}/.venv")
endif()

mark_as_superbuild(MINIMAL_ROS_DIR:PATH)
mark_as_superbuild(MINIMAL_ROS_VENV_DIR:PATH)
