#!/usr/bin/env python3
"""
Multi-model token auto-switcher for bailian provider.
Checks quota usage and switches to next available model when needed.
"""

import json
import os
from datetime import datetime
# Note: No external dependencies needed - pure JSON file tracking

# Configuration
CONFIG_DIR = "/home/w/.openclaw/agents/main/agent"
MODELS_CONFIG = f"{CONFIG_DIR}/models.json"
TRACKER_FILE = "/home/w/.openclaw/workspace/memory/model-token-tracker.json"

# Current session model (hardcoded, will need dynamic detection in real app)
CURRENT_MODEL = "qwen3.5-flash"

def load_models_config():
    """Load models configuration from OpenClaw config."""
    with open(MODELS_CONFIG, 'r') as f:
        return json.load(f)

def load_tracker():
    """Load token usage tracker."""
    if os.path.exists(TRACKER_FILE):
        with open(TRACKER_FILE, 'r') as f:
            return json.load(f)
    return None

def save_tracker(tracker):
    """Save updated tracker."""
    tracker['lastCheck'] = datetime.now().isoformat()
    with open(TRACKER_FILE, 'w') as f:
        json.dump(tracker, f, indent=2)

def query_model_usage(model_id):
    """
    Query actual usage from Bailian API.
    Note: Bailian doesn't provide direct quota API, so we simulate based on session logging.
    Returns estimated usage (actual tracking requires parsing conversation logs).
    """
    # For now, return current tracker value (will update after each message via main session)
    # In production, this would call Bailian dashboard API or track via message counting
    return {
        'used': 0,  # Placeholder - will be updated by main session
        'limit': 1000000,
        'remaining': 1000000
    }

def switch_to_next_model(current_model, fallback_order):
    """Find and return the next available model."""
    try:
        idx = fallback_order.index(current_model)
        next_idx = (idx + 1) % len(fallback_order)
        return fallback_order[next_idx]
    except ValueError:
        print(f"Model {current_model} not in fallback order, returning first option")
        return fallback_order[0]

def get_current_usage_percent(tracker, model_id):
    """Get usage percentage for a model."""
    if model_id in tracker.get('models', {}):
        model_data = tracker['models'][model_id]
        return (model_data['used'] / model_data['limit']) * 100
    return 0

def main():
    print("=== Multi-model Token Auto-Switcher ===")
    print(f"Current time: {datetime.now().isoformat()}")
    
    # Load configs
    models_config = load_models_config()
    tracker = load_tracker() or {
        "provider": "bailian",
        "freeTokenLimit": 1000000,
        "models": {},
        "fallbackOrder": ["qwen3.5-flash", "qwen-flash"],
        "lastCheck": None
    }
    
    # Initialize models if empty
    bailian_provider = models_config['providers'].get('bailian', {})
    for model in bailian_provider.get('models', []):
        mid = model['id']
        if mid not in tracker.get('models', {}):
            tracker['models'][mid] = {
                'used': 0,
                'limit': 1000000,
                'remaining': 1000000,
                'lastReset': datetime.now().strftime('%Y-%m-%d')
            }
    
    # Check all models usage (simulated for now)
    fallback_order = tracker.get('fallbackOrder', ['qwen3.5-flash'])
    current_usage = get_current_usage_percent(tracker, CURRENT_MODEL)
    
    print(f"\nCurrent model: {CURRENT_MODEL}")
    print(f"Usage: {current_usage:.1f}%")
    
    # Decision logic
    recommended_action = None
    new_model = None
    
    if current_usage >= 90:
        recommended_action = "CRITICAL: Current model nearly exhausted!"
        new_model = switch_to_next_model(CURRENT_MODEL, fallback_order)
        print(f"\n⚠️  {recommended_action}")
        print(f"   Switching to: {new_model}")
    
    elif current_usage >= 70:
        recommended_action = "WARNING: Approaching limit (70%+)"
        print(f"\n⚡  {recommended_action}")
        print(f"   Monitor closely. Current model has {tracker['models'][CURRENT_MODEL]['remaining']} tokens remaining.")
    
    else:
        print("\n✓  All systems normal. Model usage is healthy.")
    
    # Save tracker
    save_tracker(tracker)
    print(f"\nTracker saved to: {TRACKER_FILE}")
    
    # Return result for calling script
    return {
        'current_model': CURRENT_MODEL,
        'usage_percent': current_usage,
        'action': recommended_action,
        'new_model': new_model
    }

if __name__ == "__main__":
    result = main()
    print(f"\nResult: {json.dumps(result)}")
