```bash
# make the script excutable 
chmod +x run-dev.sh

# start both services
./run-dev.sh start

# check status
./run-dev.sh status

# tail logs
./run-dev.sh logs backend
./run-dev.sh logs frontend
./run-dev.sh logs all

# stop everything
./run-dev.sh stop

# docker compose
./run-dev.sh docker
```