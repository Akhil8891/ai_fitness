# AI Fitness - API Setup Guide

## Getting Started with Food Detection AI

### Option 1: AI Calorie Detector (Recommended - No Setup Required)
- ✅ Works offline - no API key needed
- ✅ Uses Google ML Kit Image Labeling
- ✅ Fast and accurate for 45+ foods
- ✅ No internet required

**Location:** Dashboard → "AI Calorie Detector" (Red Button)

---

## Option 2: ChatGPT Food Detector (Advanced)
- 🤖 Powered by OpenAI GPT-4 Vision
- 🌐 Requires internet + API key
- 🎯 More accurate & detailed analysis
- 💰 Costs money per API call

### Setup Steps:

#### Step 1: Create OpenAI Account
1. Go to [https://platform.openai.com](https://platform.openai.com)
2. Sign up or log in with your account
3. Click "Billing" → Set up payment method (required)

#### Step 2: Get API Key
1. Go to [https://platform.openai.com/api-keys](https://platform.openai.com/api-keys)
2. Click "+ Create new secret key"
3. Copy the key (starts with `sk-`)
4. ⚠️ Save it somewhere safe - you can't view it again!

#### Step 3: Add to AI Fitness App
1. Open AI Fitness App
2. Go to Dashboard
3. Tap "ChatGPT Food Detector" (Green Button)
4. Tap Settings Icon (⚙️) in top right
5. Paste your API key in the dialog
6. Tap "SET API KEY"

#### Step 4: Start Using
- Tap CAMERA to scan food
- Tap GALLERY to upload photos
- Wait for ChatGPT analysis
- View detailed nutrition breakdown

---

## Pricing Information

### OpenAI GPT-4 Vision API Costs
- Image analysis: $0.01 per image (approximately)
- Text processing: Included in image cost
- Monthly free credits: $5-$25 (for new accounts)

### Example Monthly Usage
- 100 food scans/month ≈ $1
- 500 food scans/month ≈ $5
- 1000 food scans/month ≈ $10

**Tip:** You can set usage limits in your OpenAI account settings to avoid surprise charges.

---

## Security Notes

✅ Your API key is stored **locally on your device**
✅ Never shared with our servers
✅ Only sent directly to OpenAI
✅ You can revoke the key anytime on platform.openai.com

---

## Troubleshooting

### "Invalid API Key" Error
- Check that you copied the full key (should start with `sk-`)
- Make sure your OpenAI account has billing set up
- Regenerate a new key from the website

### "Analysis Failed" Error
- Check your internet connection
- Verify API key is still valid
- Check your OpenAI account usage/limits
- Try a different food image

### No Response / Timeout
- Ensure internet is connected
- The API request may take 10-30 seconds
- Try a clearer, well-lit food photo

---

## Support

For more help:
- OpenAI Docs: [https://platform.openai.com/docs](https://platform.openai.com/docs)
- GPT-4 Vision Guide: [https://platform.openai.com/docs/guides/vision](https://platform.openai.com/docs/guides/vision)
