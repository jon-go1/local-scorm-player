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

    // Log that the API is ready
    console.log('[LocalSCORMPlayer] SCORM 1.2 API initialized');
})();
