document.addEventListener('DOMContentLoaded', function() {
  const apiUrl = 'https://YOUR_API_GATEWAY_URL/visit'; // You will replace this later

fetch(apiUrl, { method: 'POST' })
    .then(response => response.json())
    .then(data => {
    const countElement = document.getElementById('visitor-count');
    countElement.textContent = data.count;
    })
    .catch(error => {
    console.error('Error fetching visitor count:', error);
    const countElement = document.getElementById('visitor-count');
    countElement.textContent = 'Error';
    });
});