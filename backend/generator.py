import firebase_admin
from firebase_admin import credentials, firestore
import google.generativeai as genai
from datetime import datetime
import re
import json

# For dev-test
COLLECTION_NAME = "Duel_Tasks_Dev"
# For production
# COLLECTION_NAME = "Duel_Tasks"

# Setup Firebase Admin
cred = credentials.Certificate("backend/service_account.json")
firebase_admin.initialize_app(cred)
db = firestore.client()

# Setup Gemini AI
genai.configure(api_key="YOUR_GEMINI_API_KEY")
model = genai.GenerativeModel('gemini-1.5-pro')

def split_text_en(text):
    """Splits English text into sentences using regex for proper segmentation."""
    # Matches sentences ending with . ! or ?
    pattern = re.compile(r'([^.!?]+[.!?]?)')
    return [m.group(0).strip() for m in pattern.finditer(text) if m.group(0).strip()]

def fetch_and_upload():
    prompt = """
    Task for Literary Analysis Expert:
    1. Search for a 150-200 word excerpt of high-quality English literature (e.g., classic or contemporary award-winning prose).
    2. Analyze its syntactic rhythm, vocabulary density, and stylistic nuances.
    3. Generate an AI imitation that is indistinguishable in style from the original.
    4. Output strictly in JSON format:
    {
      "human_text": "original excerpt",
      "ai_text": "ai imitation",
      "author": "author name",
      "source": "book or work title",
      "url": "source reference link"
    }
    """
    
    print("Fetching literary gems from Gemini...")
    response = model.generate_content(prompt)
    
    # Clean the output to ensure it's valid JSON
    raw_json = response.text.replace('```json', '').replace('```', '').strip()
    data = json.loads(raw_json)

    # Structure data for Firestore
    task = {
        "segments_human": split_text_en(data['human_text']),
        "segments_ai": split_text_en(data['ai_text']),
        "meta": {
            "author": data['author'],
            "source": data['source'],
            "url": data['url']
        },
        "answer": "A", # Logic: A is always Human, frontend will shuffle them
        "created_at": firestore.SERVER_TIMESTAMP
    }

    # Add to collection
    db.collection(COLLECTION_NAME).add(task)
    print(f"Successfully uploaded: {data['author']} - {data['source']}")

def upload_mock_task():
    # MOCK DATA: Directly defining the content to test the pipeline
    data = {
        "human_text": "The old clock on the mantelpiece ticked away the seconds of a life nearly spent. Outside, the fog pressed against the glass like a silent ghost.",
        "ai_text": "The antique timepiece sat quietly while the minutes escaped into the past. Beyond the window, thick mist clung to the pane like a cold spirit.",
        "author": "Mock Author",
        "source": "Mock Book Title",
        "url": "http://example.com"
    }
    
    task = {
        "segments_human": split_text_en(data['human_text']),
        "segments_ai": split_text_en(data['ai_text']),
        "meta": {
            "author": data['author'],
            "source": data['source'],
            "url": data['url']
        },
        "answer": "A", # A is always human
        "created_at": datetime.now()
    }

    # Upload to collection
    db.collection(COLLECTION_NAME).add(task)
    print("Mock task uploaded to Firestore successfully!")

if __name__ == "__main__":
    # Run it a few times to get some questions in your database
    for i in range(3):
        try:
            # fetch_and_upload()
            upload_mock_task()
        except Exception as e:
            print(f"Error: {e}")