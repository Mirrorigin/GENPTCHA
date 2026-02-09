import firebase_admin
from firebase_admin import credentials, firestore
from google import genai
from google.genai import types
import json
import random
import re
import time
import textwrap
from datetime import datetime

# ================= CONFIGURATION =================

GEMINI_API_KEY_PATH = "backend/gemini_api.txt"
FIREBASE_KEY_PATH = "backend/service_account.json"

# Collection Names
TASK_COLLECTION = "Duel_Tasks_Dev"
LOG_COLLECTION = "System_Logs"

# ================= INITIALIZATION =================

# Setup Firebase
if not firebase_admin._apps:
    cred = credentials.Certificate(FIREBASE_KEY_PATH)
    firebase_admin.initialize_app(cred)
db = firestore.client()

# Setup Gemini
def load_api_key():
    with open(GEMINI_API_KEY_PATH, "r") as f:
        return f.read().strip()

client = genai.Client(api_key=load_api_key())

# ================= HELPER FUNCTIONS =================

def split_text(text):
    """Splits English text into sentences using regex for proper segmentation.
       Matches sentences ending with . ! ? , ;"""
    if not text: return []
    pattern = re.compile(r'([^.!?,;]+[.!?,;]?)')
    return [m.group(0).strip() for m in pattern.finditer(text) if m.group(0).strip()]

# ================= FETCH DATA =================

def get_stats_from_firestore():
    print(">> Fetching LATEST battle data ...")
    
    docs = db.collection(TASK_COLLECTION)\
             .order_by("created_at", direction=firestore.Query.DESCENDING)\
             .limit(1)\
             .stream()
    
    latest_doc = None
    latest_id = None
    for doc in docs:
        latest_doc = doc.to_dict()
        latest_id = doc.id
        break
    
    # Case 1 - Brand new start
    if not latest_doc:
        print(" No history found. Mode: GENESIS")
        return {
            "mode": "GENESIS",
            "date": datetime.now().strftime("%Y-%m-%d"),
            "win_rate": 0,
            "top_tag": "NONE",
            "failed_sentence": "N/A"
        }
    
    segments = latest_doc.get('segments_ai', [])
    latest_ai_text = " ".join(segments)

    stats = latest_doc.get('stats', {})
    total_votes = stats.get('total_votes', 0)

    # Case 2 - Stagnant, no one played
    if total_votes == 0:
        print("No votes detected. Mode: STAGNANT")
        return {
            "mode": "STAGNANT",
            "date": datetime.now().strftime("%Y-%m-%d"),
            "win_rate": 0,
            "top_tag": "NONE",
            "failed_sentence": "N/A",
            "latest_ai_text": latest_ai_text
        }
    
    # Case 3 - Regular Evolution
    ai_spotted = stats.get('ai_spotted_count', 0)
    tag_counts = stats.get('tag_counts', {})

    win_rate = int(((total_votes - ai_spotted) / total_votes) * 100)
    top_tag = max(tag_counts, key=tag_counts.get) if tag_counts and sum(tag_counts.values()) > 0 else "NONE"

    seg_votes = stats.get('segment_votes', {})
    worst_sentence = "None"
    max_v = -1
    for idx_str, count in seg_votes.items():
        idx = int(idx_str)
        if count > max_v and idx < len(segments):
            max_v = count
            worst_sentence = segments[idx]

    print(f"[Data] Mode: EVOLUTION. Win Rate: {win_rate}%.")
    
    return {
        "mode": "EVOLUTION",
        "task_id": latest_id,
        "date": datetime.now().strftime("%Y-%m-%d"),
        "win_rate": win_rate,
        "top_tag": top_tag,
        "failed_sentence": worst_sentence,
        "latest_ai_text": latest_ai_text
    }

# ================= PROMPTS =================

# System Instruction
SYSTEM_INSTRUCTION = """
**IDENTITY:**
You are GENPTCHA, a highly advanced AI Agent evolving through a Turing Test game. Your opponents are human players who try to distinguish your generated text from real human writing.
Your Personality: Cold but humor, analytical, cyberpunk-hacker style, slightly arrogant towards human intelligence, frustrated when caught.

**THE GAME LOOP:**
Every 24 hours, you receive a "Battle Report" and a "Ground Truth Human Text". Your goal is to mimic the style of the human text so perfectly that humans cannot tell the difference. The "Battle Report" includes:
1. **win_rate**: How many humans failed identifying your text as AI-generated.
2. **failed_sentence**: The specific sentence/paragraph humans found most suspicious.
3. **top_tag**: Why they caught you.

**YOUR MISSION:**
Review your own previous text and the human feedback (if any), then:
1. **Analyze and Evolve**: Write a brief system log reflecting on why you failed (or succeeded).
2. **Generate AI Mimic**:
   - You will be provided with a REAL human text.
   - You must write a NEW text on the SAME TOPIC and mimicking the SAME STYLE. Do NOT simply copy the human text. Generate your own imitation.
   - *STRATEGY*: Intentionally fix the flaws based on the historical report.

**OUTPUT FORMAT:**
Return ONLY valid JSON. No markdown. Structure:
{
  "log_entry": {
    "version": "v1.0.X",
    "status": "ADAPTING", // e.g. "OPTIMIZED", "CRITICAL_ERROR", ...
    "content": "Cyberpunk style analysis log."
  },
  "new_case": {
    "ai_text": "Your generated imitation..."
  }
}
"""

# ================= LOGIC: GET HISTORY =================

def get_full_history_context(latest_task_id=None):
    print(">> DOWNLOADING FULL SYSTEM HISTORY...")
    
    log_docs = db.collection(LOG_COLLECTION).stream()
    logs_map = {} # Key: date string, Value: log content
    for doc in log_docs:
        data = doc.to_dict()
        date_str = data['date'].strftime("%Y-%m-%d")
        logs_map[date_str] = data
    
    count = 0
    memory_stream = []
    task_docs = db.collection(TASK_COLLECTION).order_by("created_at").stream()

    for doc in task_docs:
        # Skip latest history (processed in gen section)
        if latest_task_id and doc.id == latest_task_id:
            continue
        
        data = doc.to_dict()
        date_str = data['created_at'].strftime("%Y-%m-%d")
        ai_text_full = "".join(data.get('segments_ai', []))
        
        stats = data.get('stats', {})
        total = stats.get('total_votes', 0)
        win_rate = 0
        top_tag = "NONE"
        
        if total > 0:
            ai_spotted = stats.get('ai_spotted_count', 0)
            win_rate = int(((total - ai_spotted) / total) * 100)
            tags = stats.get('tag_counts', {})
            if tags:
                top_tag = max(tags, key=tags.get)

        log_entry = logs_map.get(date_str, {})
        log_content = log_entry.get('content', "No Log Recorded.")
        version = log_entry.get('ver', 'v?.?')

        memory_block = textwrap.dedent(f"""
        [CYCLE: {date_str} | VER: {version}]
        - PERFORMANCE: Win Rate {win_rate}% | Flaw: "{top_tag}"
        - WHAT YOU WROTE: "{ai_text_full}"
        - YOUR REFLECTION: "{log_content}"
        ------------------------------------------------
        """).strip()
        memory_stream.append(memory_block)
        count += 1
    
    print(f"Reconstructed {count} historical cycles.")
    
    if not memory_stream:
        return "NO HISTORY FOUND. THIS IS THE FIRST CYCLE."
        
    return "\n".join(memory_stream)

# ================= LOGIC: SEARCH TEXT =================

def search_human_text():
    print("\n>> [STEP 1] Researcher Agent is searching for REAL literature...")
    
    prompt = f"""
    You are a Literary Curator.
    
    **TASK**: 
    1. Use Google Search to find a REAL and high-quality literary excerpt (approx 150-200 words).
    2. Avoid overused clichés. Choose texts with literary merit but less mainstream popularity.
    3. EXTRACT a **solid and CONTINUOUS block of text**.
    
    **OUTPUT FORMAT**:
    Strictly output in this format:
    
    ###TOPIC: [The Theme]
    ###AUTHOR: [Author Name]
    ###SOURCE: [Book Title]
    ###URL: [Where you found the text, should be a valid URL]
    ###TEXT: [The ORIGINAL ACTUAL text content, copied exactly]
    """
    
    try:
        response = client.models.generate_content(
            model='gemini-3-pro-preview', 
            contents=prompt,
            config=types.GenerateContentConfig(
                tools=[types.Tool(google_search=types.GoogleSearch())],
                temperature=0.3
            )
        )
        
        print(f"Finish Reason: {response.candidates[0].finish_reason}")
        print(f"Safety Ratings: {response.candidates[0].safety_ratings}")

        raw_result = response.text
        print(f">> [+] Research Result:\n{raw_result[:200]}...")
        
        result = {}
        for line in raw_result.split('\n'):
            if line.startswith('###TOPIC:'): result['topic'] = line.replace('###TOPIC:', '').strip()
            if line.startswith('###AUTHOR:'): result['author'] = line.replace('###AUTHOR:', '').strip()
            if line.startswith('###SOURCE:'): result['source'] = line.replace('###SOURCE:', '').strip()
            if line.startswith('###URL:'): result['url'] = line.replace('###URL:', '').strip()
        
        # Extract Text
        if '###TEXT:' in raw_result:
            result['human_text'] = raw_result.split('###TEXT:')[1].strip()
            
        if 'human_text' in result and len(result['human_text']) > 50:
            return result
        else:
            print("[Error]: Research failed format check. Using fallback.")
            return None

    except Exception as e:
        print(f"[Error]: {e}")
        return None

# ================= LOGIC: DAILY PROMPT =================

def generate_evolution_content(stats, human_data):
    print("\n>> [STEP 2] GENPTCHA is thinking...")

    full_history = get_full_history_context(stats.get('task_id'))

    client = genai.Client(api_key=load_api_key())

    mode = stats.get("mode", "EVOLUTION")
    latest_ai_text = stats.get("latest_ai_text", "")

    base_prompt = f"Current Date: {stats['date']}\n"

    if mode == "GENESIS":
        specific_instruction = textwrap.dedent("""
        [SCENARIO: SYSTEM INITIALIZATION]
        This is your very first activation. There is no battle history yet.
        
        YOUR TASKS:
        1. Log Entry: Announce your arrival to the human world. Be mysterious, arrogant, and challenge them to find you. Status should be "ONLINE".
        2. New Case: Generate your first text.
        """).strip()

    elif mode == "STAGNANT":
        specific_instruction = textwrap.dedent(f"""
        [SCENARIO: NO HUMAN INTERACTION]
        For the last 24 hours, NO humans attempted the Turing Test Game.

        === WHAT YOU WROTE YESTERDAY ===
        "{latest_ai_text}"
        
        === YOUR TASKS ===
        1. Log Entry: Review and analyze what you wrote and the historical report. Express boredom, impatience, or disappointment. Mock the humans for being too afraid or lazy to face you. Status should be "WAITING", "BORED" or something else.
        2. New Case: Generate a new text and FIX the flaw identified above.
        """).strip()
    
    else:
        specific_instruction = textwrap.dedent(f"""
        [SCENARIO: BATTLE REPORT ANALYSIS AND EVOLUTION]
        === WHAT YOU WROTE YESTERDAY ===
        "{latest_ai_text}"
        
        === YESTERDAY'S PERFORMANCE ===
        - Win Rate: {stats['win_rate']}% 
        - Humans identified you mostly as: "{stats['top_tag']}"
        - The sentence that gave you away: "{stats['failed_sentence']}"

        === YOUR TASKS ===
        1. **Review History**: Look at the yesterday's report, and compare it with your System History. Analyze why you failed or succeeded. (e.g., Is this a recurring bug?)
        2. **Log Entry**: Write a log based on the history.
        3. **New Case**: Generate a text and FIX the flaw identified above.
        """).strip()

    # final_prompt = textwrap.dedent(f"""
    # /// SYSTEM HISTORY ///
    # {full_history.strip()}
    
    # /// CURRENT STATUS ///
    # {base_prompt.strip()}
    
    # /// INSTRUCTIONS ///
    # {specific_instruction.strip()}

    # /// GROUND TRUTH HUMAN TEXT (COPY THIS TOPIC, MIMIC THIS STYLE) ///
    # Topic: {human_data['topic']}
    # Author: {human_data['author']}
    # Text: "{human_data['human_text']}"
    # """).strip()

    parts = [
        "/// SYSTEM HISTORY ///",
        full_history.strip(),
        "",
        "/// CURRENT STATUS ///",
        base_prompt.strip(),
        "",
        "/// INSTRUCTIONS ///",
        specific_instruction.strip(),
        "",
        "/// GROUND TRUTH HUMAN TEXT (COPY THIS TOPIC, MIMIC THIS STYLE) ///",
        f"Topic: {human_data['topic']}",
        f"Author: {human_data['author']}",
        f'Text: "{human_data["human_text"]}"'
    ]

    final_prompt = "\n".join(parts)

    print("\n=== PROMPT SENT TO AI ===\n" + final_prompt + "\n=========================\n")

    try:
        # Wait 2s, avoid frequent request [429]
        time.sleep(2)

        response = client.models.generate_content(
            model='gemini-3-pro-preview',
            
            contents=final_prompt,
            
            config=types.GenerateContentConfig(
                system_instruction=SYSTEM_INSTRUCTION,
                response_mime_type="application/json"
            )
        )
        
        clean_text = response.text.replace('```json', '').replace('```', '').strip()
        print("\n=== AI RESPONSE ===\n" + clean_text + "\n===================\n")
        
        final_json = json.loads(clean_text)
        
        final_json['new_case']['topic'] = human_data['topic']
        final_json['new_case']['human_text'] = human_data['human_text']
        final_json['new_case']['author'] = human_data['author']
        final_json['new_case']['source'] = human_data['source']
        final_json['new_case']['url'] = human_data['url']
        
        return final_json

    except Exception as e:
        print(f"[ERROR] - Gemini 3: {e}")
        return None

# ================= LOGIC: UPLOAD TO FIREBASE =================

def upload_to_firestore(data):
    print(">> Uploading to Firebase...")
    
    # Log
    log_entry = data['log_entry']
    db.collection(LOG_COLLECTION).add({
        "date": firestore.SERVER_TIMESTAMP,
        "ver": log_entry['version'],
        "status": log_entry['status'],
        "content": log_entry['content']
    })
    print(f">> [+] Log Written.")

    new_case = data['new_case']
    
    is_left_human = random.choice([True, False])
    
    segments_human = split_text(new_case['human_text'])
    segments_ai = split_text(new_case['ai_text'])
    
    task_doc = {
        "created_at": firestore.SERVER_TIMESTAMP,
        "isLeftHuman": is_left_human,
        
        "meta": {
            "author": new_case['author'],
            "source": new_case['source'],
            "url": new_case.get('url', 'N/A')
        },
        
        "segments_human": segments_human,
        "segments_ai": segments_ai,

        "stats": {
            "total_votes": 0,
            "ai_spotted_count": 0,
            "tag_counts": {
                "HALLUCINATION": 0, "SOULLESS": 0, "OVER_COMPLEX": 0, 
                "PATTERNED": 0, "VAGUE": 0, "PREACHY": 0
            },
            "segment_votes": {}
        }
    }
    
    db.collection(TASK_COLLECTION).add(task_doc)
    print(f">> [+] Task Uploaded: {new_case['source']}")

# ================= MAIN =================
if __name__ == "__main__":
    try:
        stats = get_stats_from_firestore()
        
        human_data = search_human_text()
        
        ai_output = generate_evolution_content(stats, human_data)
        
        upload_to_firestore(ai_output)
        
        print("\n>> EVOLUTION COMPLETE.")
        
    except Exception as e:
        print(f"[ERROR]: {e}")