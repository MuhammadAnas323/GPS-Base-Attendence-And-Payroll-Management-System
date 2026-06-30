importScripts("https://www.gstatic.com/firebasejs/10.7.1/firebase-app-compat.js");
importScripts("https://www.gstatic.com/firebasejs/10.7.1/firebase-messaging-compat.js");

firebase.initializeApp({
    apiKey: "AIzaSyDBjuieHwZX9Fr-6tEkcFQBhP1INMmiRO8",
    projectId: "fir-task-f505a",
    messagingSenderId: "864796046490",
    appId: "1:864796046490:web:abd3a3e9ea60b1cdcc1b23"
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
    console.log("[firebase-messaging-sw.js] Received background message ", payload);
    const notificationTitle = payload.notification.title;
    const notificationOptions = {
        body: payload.notification.body,
        icon: "/icons/Icon-192.png"
    };

    self.registration.showNotification(notificationTitle, notificationOptions);
});
