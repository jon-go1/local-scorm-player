// SCORM 2004 API Implementation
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

    // SCORM 2004 API object (API_1484_11)
    var API_1484_11 = {
        Initialize: function(param) {
            return callNative('Initialize', [param || '']);
        },

        Terminate: function(param) {
            return callNative('Terminate', [param || '']);
        },

        GetValue: function(element) {
            return callNative('GetValue', [element || '']);
        },

        SetValue: function(element, value) {
            return callNative('SetValue', [element || '', value !== undefined ? String(value) : '']);
        },

        Commit: function(param) {
            return callNative('Commit', [param || '']);
        },

        GetLastError: function() {
            return callNative('GetLastError', []);
        },

        GetErrorString: function(errorCode) {
            return callNative('GetErrorString', [errorCode || '']);
        },

        GetDiagnostic: function(errorCode) {
            return callNative('GetDiagnostic', [errorCode || '']);
        }
    };

    // Expose on window
    window.API_1484_11 = API_1484_11;

    // Some content looks for the API in parent frames
    // Set up a traversal mechanism for findAPI patterns
    if (window.parent && window.parent !== window) {
        try {
            if (!window.parent.API_1484_11) {
                window.parent.API_1484_11 = API_1484_11;
            }
        } catch (e) {
            // Cross-origin restriction, ignore
        }
    }

    // Log that the API is ready
    console.log('[LocalSCORMPlayer] SCORM 2004 API initialized');
})();
