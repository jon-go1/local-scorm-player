// SCORM 1.2 API Implementation
// Injected by LocalSCORMPlayer to provide LMS communication

(function() {
    'use strict';

    // Helper function for synchronous XHR to the native bridge
    function callNative(method, params) {
        var xhr = new XMLHttpRequest();
        var url = 'scorm://api/' + method;
        if (params && params.length > 0) {
            url += '/' + params.map(encodeURIComponent).join('/');
        }
        xhr.open('GET', url, false); // Synchronous
        xhr.send();
        return xhr.responseText;
    }

    // SCORM 1.2 API object
    window.API = {
        LMSInitialize: function(param) {
            return callNative('Initialize', [param || '']);
        },

        LMSFinish: function(param) {
            return callNative('Finish', [param || '']);
        },

        LMSGetValue: function(element) {
            return callNative('GetValue', [element || '']);
        },

        LMSSetValue: function(element, value) {
            return callNative('SetValue', [element || '', value !== undefined ? String(value) : '']);
        },

        LMSCommit: function(param) {
            return callNative('Commit', [param || '']);
        },

        LMSGetLastError: function() {
            return callNative('GetLastError', []);
        },

        LMSGetErrorString: function(errorCode) {
            return callNative('GetErrorString', [errorCode || '']);
        },

        LMSGetDiagnostic: function(errorCode) {
            return callNative('GetDiagnostic', [errorCode || '']);
        }
    };

    // Also expose as SCORM_API for some content that looks for this
    window.SCORM_API = window.API;

    // Some content looks for the API in parent frames
    // Set the API on parent so child frames can find it
    if (window.parent && window.parent !== window) {
        try {
            if (!window.parent.API) {
                window.parent.API = window.API;
            }
        } catch (e) {
            // Cross-origin restriction, ignore
        }
    }

    // Also set on top window if accessible
    if (window.top && window.top !== window) {
        try {
            if (!window.top.API) {
                window.top.API = window.API;
            }
        } catch (e) {
            // Cross-origin restriction, ignore
        }
    }

    // Log that the API is ready
    console.log('[LocalSCORMPlayer] SCORM 1.2 API initialized');
})();
