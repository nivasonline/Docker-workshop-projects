from flask import Flask

app = Flask(__name__)
tasks = []

@app.route("/")
def show():
    return "<br>".join(tasks) or "No tasks yet"

@app.route("/add/<task>")
def add(task):
    tasks.append(task)
    return "Added: " + task
