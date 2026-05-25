import firebase_admin
from firebase_admin import credentials
from firebase_admin import firestore

def process_daily_billing():
    """Sawant Dairy: Daily cron job to process milk subscriptions."""
    try:
        # Initialize Firebase securely
        if not firebase_admin._apps:
            cred = credentials.Certificate("serviceAccountKey.json")
            firebase_admin.initialize_app(cred)
            
        db = firestore.client()
        users_ref = db.collection("Users")
        
        # Query active dairy customers
        active_customers = users_ref.where("role", "==", "dairy_customer").where("status", "==", "active").stream()
        
        processed_count = 0
        total_revenue = 0.0

        print("\n--- Initiating Sawant Dairy Daily Processor ---")
        
        for customer in active_customers:
            doc_id = customer.id
            data = customer.to_dict()
            metadata = data.get("metadata", {})
            
            liters = metadata.get("daily_milk_liters", 0)
            milk_type = metadata.get("milk_type", "Cow")
            
            # Dynamic Pricing Logic
            price_per_liter = 65 if milk_type == "Buffalo" else 50
            daily_charge = liters * price_per_liter
            
            if daily_charge > 0:
                # Atomically increment the bill in Firestore
                users_ref.document(doc_id).update({
                    "current_bill_total": firestore.Increment(daily_charge)
                })
                processed_count += 1
                total_revenue += daily_charge
                print(f"[BILLED] Customer: {doc_id} | Added: ₹{daily_charge} ({liters}L {milk_type})")

        print(f"\n[SUMMARY] Successfully processed {processed_count} customers.")
        print(f"[REVENUE] Total Daily Revenue Calculated: ₹{total_revenue}")
        print("--- Processor Shutting Down ---\n")

    except Exception as e:
        print(f"[CRITICAL ERROR] Failed to process daily billing. Details: {e}")

if __name__ == "__main__":
    process_daily_billing()