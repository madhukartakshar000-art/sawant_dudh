import firebase_admin
from firebase_admin import credentials
from firebase_admin import firestore

# ==========================================
# VIBODH CLOUD NERVE CENTER: INITIALIZATION
# ==========================================
def initialize_db():
    """Establishes a secure bridge to the Takshar Group Firebase backend."""
    try:
        if not firebase_admin._apps:
            cred = credentials.Certificate("serviceAccountKey.json")
            firebase_admin.initialize_app(cred)
            print("[SYSTEM] Firebase Admin SDK Initialized Successfully.")
        return firestore.client()
    except FileNotFoundError:
        print("[ERROR] serviceAccountKey.json is missing! Place it in the root folder.")
        return None
    except Exception as e:
        print(f"[CRITICAL ERROR] Failed to connect to Nerve Center. Details: {e}")
        return None

# ==========================================
# SAWANT DAIRY CORE: USER CREATION
# ==========================================
def create_vibodh_user(db, user_id: str, email: str, role: str, metadata: dict = None):
    """Securely injects a new user or customer into the Firestore database."""
    if db is None:
        return False

    try:
        user_ref = db.collection("Users").document(user_id)
        
        if user_ref.get().exists:
            print(f"[NOTICE] Customer ID '{user_id}' already exists. Aborting overwrite.")
            return False
            
        user_data = {
            "email": email,
            "role": role,
            "metadata": metadata or {},
            "status": "active"
        }
        
        user_ref.set(user_data)
        print(f"[SUCCESS] Vibodh User '{email}' securely added to database.")
        return True
        
    except Exception as e:
        print(f"[ERROR] Failed to execute database write. Details: {e}")
        return False

# ==========================================
# EXECUTION SCRIPT
# ==========================================
if __name__ == "__main__":
    print("\n--- Booting Vibodh Backend ---")
    db_client = initialize_db()
    
    if db_client:
        sawant_dairy_customer_data = {
            "project_node": "Sawant Doodh Dairy",
            "daily_milk_liters": 1.5,
            "milk_type": "Buffalo",
            "delivery_zone": "Chinchwad"
        }
        
        create_vibodh_user(
            db=db_client, 
            user_id="cust_sawant_001", 
            email="testcustomer@pune.local", 
            role="dairy_customer", 
            metadata=sawant_dairy_customer_data
        )
        print("--- Boot Sequence Complete ---\n")