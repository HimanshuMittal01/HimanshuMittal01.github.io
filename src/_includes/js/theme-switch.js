const toggleButton = document.querySelector(".color-mode-toggle");
console.log(toggleButton);
const toggleIcon = document.querySelector(".toggle-icon");

// Function to toggle color mode
function toggleColorMode() {
    const isDark = document.documentElement.classList.toggle("dark-mode");
    console.log(isDark)

    // Update the toggle icon
    toggleIcon.textContent = isDark ? "🌙" : "🌞";

    // Save the user's preference in localStorage
    localStorage.setItem("color-mode", isDark ? "dark" : "light");
}

// Attach the event listener
toggleButton.addEventListener("click", toggleColorMode);

// The theme class is already set by the inline script in <head>; just match the icon.
toggleIcon.textContent = document.documentElement.classList.contains("dark-mode") ? "🌙" : "🌞";
