export function isAiConfigured() {
  return Boolean(process.env.GEMINI_API_KEY && process.env.GEMINI_API_KEY.trim().length > 0);
}

async function callGemini(prompt) {
  const apiKey = process.env.GEMINI_API_KEY;
  const model = process.env.GEMINI_MODEL || 'gemini-2.5-flash';
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${encodeURIComponent(apiKey)}`;

  const res = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      contents: [{ parts: [{ text: prompt }] }],
      generationConfig: {
        temperature: 0.75,
        responseMimeType: 'application/json',
      },
    }),
  });

  if (!res.ok) {
    const errText = await res.text();
    throw new Error(`Gemini API error (${res.status}): ${errText}`);
  }

  const data = await res.json();
  const text = data?.candidates?.[0]?.content?.parts?.[0]?.text;
  if (!text) throw new Error('Empty response from Gemini API');
  return JSON.parse(text);
}

export async function generateWingmanSuggestions({ currentUser, matchUser, recentMessages }) {
  if (!isAiConfigured()) {
    return {
      configured: false,
      error: 'GEMINI_API_KEY is not configured on the backend server.',
    };
  }

  const transcript = recentMessages
    .slice(-8)
    .map((m) => `${m.senderId === currentUser.id ? currentUser.firstName : matchUser.firstName}: ${m.content}`)
    .join('\n');

  const prompt = `You are Date²'s warm, witty, Gen-Z dating Wingman.
Current user: ${currentUser.firstName}, interests: ${(currentUser.interests || []).join(', ')}.
Match: ${matchUser.firstName}, interests: ${(matchUser.interests || []).join(', ')}, prompt "${matchUser.promptQuestion}": "${matchUser.promptAnswer}".
Recent chat:
${transcript || '(No messages yet)'}

Return JSON with key "suggestions": an array of 3 short, natural, non-cringey reply ideas (under 140 chars each) tailored to their conversation and shared interests.`;

  const result = await callGemini(prompt);
  return { configured: true, suggestions: result.suggestions || [] };
}

export async function generateDatePlan({
  currentUser,
  matchUser,
  vibe,
  budget,
  neighborhood,
  preferredDateTime,
  dietaryPreferences,
}) {
  if (!isAiConfigured()) {
    return {
      configured: false,
      error: 'GEMINI_API_KEY is not configured on the backend server.',
    };
  }

  const prompt = `You are Date²'s AI Date Planner.
Plan a thoughtful first date in ${neighborhood || matchUser.city || currentUser.city || 'Brooklyn, NY'} for ${currentUser.firstName} (interests: ${(currentUser.interests || []).join(', ')}) and ${matchUser.firstName} (interests: ${(matchUser.interests || []).join(', ')}).
Requested vibe: ${vibe || 'Casual & creative'}.
Budget: ${budget || 'Under ₹1,500'}.
Preferred date/time: ${preferredDateTime || 'This Saturday evening'}.
Dietary preferences: ${dietaryPreferences || 'None'}.
Return JSON with keys:
- "title": catchy short date title
- "summary": 1-2 sentence overview
- "stops": array of 3 objects { "time": string, "place": string, "activity": string, "estimatedCost": string }
- "estimatedBudget": string`;

  const result = await callGemini(prompt);
  return { configured: true, plan: result };
}
