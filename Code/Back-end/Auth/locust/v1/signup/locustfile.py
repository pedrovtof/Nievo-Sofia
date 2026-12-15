from email import header
from operator import length_hint
import random
import string
from wsgiref.headers import Headers
from locust import HttpUser, task, tag
from datetime import date, timedelta

random_date_start = date(1900, 1, 1)
random_date_end = date(2150, 12, 31)
random_date_delta = (random_date_end - random_date_start).days

random_str_length = 4

class SingupUser(HttpUser):
    
    @tag('singup','v1','auth')
    @task
    def SingupUser(self):
        self.client.post(
            "/api/v1/signup/user", 
            headers={
                "x-forwarded-for":"abc",
                "user-agent":"Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Code/1.144.0 Chrome/150.0.7871.250 Electron/43.8.3 Safari/537.36",
                "x-device-id":"avc",
                "client_ip": "127.0.0.1"
            },
            json={
                "nick_name": "string",
                "email": f"{''.join(random.choices(string.ascii_letters + string.digits, k=random_str_length))}@example.com",
                "password": "Str0nG&1",
                "accept_terms": True,
                "term_code": "signup-teste",
                "term_version": 1,
                "born_date": f"2000-01-01",
            }
        )
        