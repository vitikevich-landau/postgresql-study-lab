@echo off
setlocal DisableDelayedExpansion
pushd "%~dp0"
if errorlevel 1 (
    >&2 echo Cannot open the lab directory.
    exit /b 1
)

where /q docker.exe
if errorlevel 1 (
    >&2 echo Docker is required. Install Docker Desktop and start it before launching the lab.
    set "status=1"
    goto :done
)

docker compose version >nul 2>&1
set "status=%errorlevel%"
if not "%status%"=="0" (
    >&2 echo Docker Compose v2 is required. Update Docker Desktop and try again.
    goto :done
)

docker info --format "{{.ServerVersion}}" >nul
set "status=%errorlevel%"
if not "%status%"=="0" (
    >&2 echo Start Docker Desktop and wait for its engine to be ready, then try again.
    goto :done
)

echo Preparing the lab files. The first run may download images and database dumps.
docker compose run --rm --no-deps prepare
set "status=%errorlevel%"
if not "%status%"=="0" (
    >&2 echo Preparation failed. See the Docker output above.
    goto :done
)

echo Starting PostgreSQL and pgAdmin and waiting for them to be ready.
docker compose up -d --wait --wait-timeout 1800 sql-postgres-16 sql-postgres-18 sql-pgadmin
set "status=%errorlevel%"
if not "%status%"=="0" (
    >&2 echo Startup failed. See the Docker output above.
    goto :done
)

set "pgadmin_address="
for /f "delims=" %%A in ('docker compose port sql-pgadmin 80') do set "pgadmin_address=%%A"
if not defined pgadmin_address (
    >&2 echo Docker did not report a published pgAdmin address.
    set "status=1"
    goto :done
)

echo pgAdmin is ready at http://%pgadmin_address%
if not "%LAB_NO_BROWSER%"=="1" start "" "http://%pgadmin_address%"

:done
popd
exit /b %status%
