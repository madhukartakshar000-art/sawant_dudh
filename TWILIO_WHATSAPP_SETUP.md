# Twilio WhatsApp Setup Guide for Sawant Dairy

## Step 1: Create a Twilio Account

1. Go to [Twilio Console](https://www.twilio.com/console)
2. Sign up for a free account (includes $15 credit)
3. Verify your email and phone number
4. Go to **Console Dashboard**

## Step 2: Create WhatsApp Service

### In Twilio Console:

1. Navigate to **Messaging → Channels → WhatsApp**
2. Click "Get Started with WhatsApp"
3. Click "Create new WhatsApp Sender"
4. Choose **Sandbox** (for testing) or **Production** (for real deployment)

### For Sandbox (Testing):

1. You'll get a **sandbox number** like `+14155238886`
2. Customers must join your sandbox by sending `join <code>` to the number
3. This is free but limited to testing
4. Get the join code from your WhatsApp Sandbox settings

### For Production:

1. Request access to WhatsApp Business API
2. Complete Meta's verification process
3. Register your business phone number
4. This requires Meta Business account setup

## Step 3: Get Your Credentials

In Twilio Console, go to **Account → API Keys & Tokens**:

- **Account SID**: Copy this value
- **Auth Token**: Copy this value (keep it secret!)

In **Messaging → Channels → WhatsApp**, find your:

- **WhatsApp Phone Number**: e.g., `whatsapp:+14155238886`

## Step 4: Update app_secrets.dart

Edit `lib/utils/app_secrets.dart`:

```dart
// Twilio WhatsApp Credentials
const String twilioSid = 'AC...'; // Your Account SID
const String twilioToken = 'your_auth_token_here'; // Your Auth Token
const String twilioWhatsAppNumber = 'whatsapp:+14155238886'; // Your WhatsApp number
```

## Step 5: Test the Setup (Sandbox)

### Option A: Manual Test

```bash
# Using curl from terminal
curl -X POST https://api.twilio.com/2010-04-01/Accounts/YOUR_SID/Messages.json \
  -d "From=whatsapp:+14155238886" \
  -d "To=whatsapp:+919876543210" \
  -d "Body=Hello from Twilio!" \
  -u YOUR_SID:YOUR_TOKEN
```

### Option B: In-App Test

1. Open the app and navigate to Profile Preferences
2. Enable WhatsApp Notifications
3. Place a test order
4. Check if WhatsApp message is received

## Step 6: Production Deployment

When ready for production:

1. **Set up Meta Business Account** (if not done)
2. **Register phone number** with Meta
3. **Complete verification** process
4. **Update credentials** in `app_secrets.dart`
5. **Change twilioWhatsAppNumber** to your registered number
6. **Deploy to production**

## Message Templates (Optional)

For production, you can create pre-approved message templates for:
- Order confirmation
- Pickup reminders
- Delivery notifications

This reduces costs (~0.006 USD vs ~0.06 USD per message)

## Cost Estimation

| Channel | Sandbox | Outbound | Inbound |
|---------|---------|----------|---------|
| WhatsApp | Free | ₹0.30-0.60 | ₹0.30-0.60 |
| SMS | Free (trial) | ₹1-2 | ₹1-2 |

## Troubleshooting

### Messages Not Sending

1. Check `notification_logs` collection in Firestore
2. Verify credentials in `app_secrets.dart`
3. Check if customer joined sandbox (for sandbox testing)
4. Ensure phone number format is correct: `+91XXXXXXXXXX`

### Sandbox Limitations

- Only approved numbers can receive messages
- Each number must join the sandbox first
- Sandbox credentials expire after 24 hours of inactivity

### Production Readiness

- WhatsApp message templates are recommended
- Set up webhook to handle incoming messages (optional)
- Monitor delivery rates in Twilio Dashboard
- Set up alerts for failed messages

## Next Steps

1. Set up Firestore security rules to protect credentials
2. Create environment-based configuration (dev/prod)
3. Implement message retry logic for failed deliveries
4. Add WhatsApp media support (images, documents)

## Resources

- [Twilio WhatsApp Docs](https://www.twilio.com/docs/whatsapp)
- [Message API Reference](https://www.twilio.com/docs/sms/api/message-resource)
- [WhatsApp Best Practices](https://www.twilio.com/docs/whatsapp/best-practices)
- [Pricing Calculator](https://www.twilio.com/pricing/messaging)
