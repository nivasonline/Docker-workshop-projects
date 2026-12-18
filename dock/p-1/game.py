import random

n = random.randint(1, 10)

while True:
    g = int(input("Guess 1-100: "))
    if g == n:
        print("Correct!")
        break
    print("Try again")
