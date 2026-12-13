echo "Install CMake for building Sushi-style apps"

# The sushi-app agent skill now builds apps with CMake, Qt 6's own build
# system, as Folio does, rather than qmake6.
sushi-pkg-add cmake
