const http = require("http");

http.createServer((req, res) => {
    res.end("Hello from Node in Docker!");
}).listen(3000);
