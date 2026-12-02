from flask import Flask, request, render_template, redirect, url_for, session
import os
from pymongo import MongoClient

app = Flask(__name__)
app.secret_key = os.environ.get("SECRET_KEY", "supersecretkey")

# Connect to MongoDB
mongo_uri = os.environ.get("MONGO_URI", "mongodb://mongo:27017/bank_app")
client = MongoClient(mongo_uri)
db = client.get_database()
users_collection = db.users

@app.route('/')
def home():
    return redirect(url_for('login'))

@app.route('/register', methods=['GET', 'POST'])
def register():
    if request.method == 'POST':
        username = request.form.get('username')
        password = request.form.get('password')
        
        if users_collection.find_one({"username": username}):
            return "User already exists! <a href='/register'>Try again</a>"
            
        users_collection.insert_one({
            "username": username, 
            "password": password, 
            "balance": 0.0, 
            "transactions": []
        })
        return redirect(url_for('login'))
    return render_template('register.html')

@app.route('/login', methods=['GET', 'POST'])
def login():
    if request.method == 'POST':
        username = request.form.get('username')
        password = request.form.get('password')
        
        user = users_collection.find_one({"username": username})
        if user and user['password'] == password:
            session['username'] = username
            return redirect(url_for('dashboard'))
        return "Invalid credentials! <a href='/login'>Try again</a>"
    return render_template('login.html')

@app.route('/dashboard')
def dashboard():
    if 'username' not in session:
        return redirect(url_for('login'))
        
    user = users_collection.find_one({"username": session['username']})
    return render_template('dashboard.html', username=user['username'], balance=user['balance'], transactions=user.get('transactions', []))

@app.route('/update_balance', methods=['POST'])
def update_balance():
    if 'username' not in session:
        return redirect(url_for('login'))
    
    action = request.form.get('action')
    amount = float(request.form.get('amount', 0))
    username = session['username']
    user = users_collection.find_one({"username": username})

    if action == 'deposit':
        new_balance = user['balance'] + amount
        users_collection.update_one({"username": username}, {
            "$set": {"balance": new_balance},
            "$push": {"transactions": f"Deposit: ${amount}"}
        })
    elif action == 'withdraw':
        if user['balance'] >= amount:
            new_balance = user['balance'] - amount
            users_collection.update_one({"username": username}, {
                "$set": {"balance": new_balance},
                "$push": {"transactions": f"Withdraw: ${amount}"}
            })
        else:
            return "Insufficient funds! <a href='/dashboard'>Go back</a>"
            
    return redirect(url_for('dashboard'))

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)