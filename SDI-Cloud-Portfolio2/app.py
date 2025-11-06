#!/usr/bin/env python3
"""
SDI-Cloud Portfolio 2 - Lesson 7
Simple Flask web application for Docker demonstration
"""

from flask import Flask, jsonify
import socket
import os
from datetime import datetime

app = Flask(__name__)

@app.route('/')
def home():
    """Main page with container info"""
    return jsonify({
        'message': 'SDI-Cloud Portfolio 2 - Docker Demo',
        'container_id': socket.gethostname(),
        'timestamp': datetime.now().isoformat(),
        'version': '1.0'
    })

@app.route('/health')
def health():
    """Health check endpoint"""
    return jsonify({
        'status': 'healthy',
        'timestamp': datetime.now().isoformat()
    })

@app.route('/info')
def info():
    """System information"""
    return jsonify({
        'hostname': socket.gethostname(),
        'python_version': os.sys.version,
        'environment': dict(os.environ)
    })

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=8080, debug=False)
