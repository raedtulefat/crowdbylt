document.addEventListener('DOMContentLoaded', () => {
  const container = document.getElementById('crowdbylt-ai-agent-container');
  if (!container) return;

  const trigger = document.getElementById('crowdbylt-ai-agent-trigger');
  const message = document.querySelector('.crowdbylt-ai-agent-message');

  trigger.addEventListener('click', async () => {
    const currentState = container.getAttribute('data-state');

    if (currentState === 'thinking' || currentState === 'responding') {
      container.setAttribute('data-state', 'idle');
    } else {
      const pingUrl = container.dataset.pingUrl;
      container.setAttribute('data-state', 'thinking');
      message.textContent = "Thinking...";

      try {
        if (!pingUrl) throw new Error('AI agent ping URL is not configured.');

        const response = await fetch(pingUrl, {
          headers: { Accept: 'application/json' },
          credentials: 'same-origin'
        });
        const data = await response.json();

        container.setAttribute('data-state', 'idle');
        message.textContent = data.message || "I'm here and ready. How can I help you next?";
      } catch (error) {
        container.setAttribute('data-state', 'idle');
        message.textContent = error.message || 'AI agent is offline.';
      }
    }
  });
});
