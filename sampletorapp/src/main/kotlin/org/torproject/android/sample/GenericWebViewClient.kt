/*
 * Copyright (c) 2018 Michael Pöhn
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 * http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */
package org.torproject.android.sample

import android.util.Log
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import java.io.BufferedInputStream
import java.io.ByteArrayInputStream
import java.io.IOException
import java.net.HttpURLConnection
import java.net.InetSocketAddress
import java.net.Proxy
import java.net.URL

const val SOCKS_PROXY_PORT = 9050

class GenericWebViewClient(
    private var requestCounter: Int = 0,
    private val requestCounterListener: RequestCounterListener
) : WebViewClient() {

    fun interface RequestCounterListener {
        fun countChanged(requestCount: Int)
    }

    override fun shouldInterceptRequest(
        v: WebView, request: WebResourceRequest
    ): WebResourceResponse {

        requestCounterListener.countChanged(requestCounter++)
        val urlString = request.url.toString().substringBefore("#").trim()

        try {
            val proxy = Proxy(Proxy.Type.SOCKS, InetSocketAddress("localhost", SOCKS_PROXY_PORT))
            val connection = URL(urlString).openConnection(proxy) as HttpURLConnection
            connection.requestMethod = request.method
            request.requestHeaders.forEach { (k, v) -> connection.setRequestProperty(k, v) }

            val mimeType =
                if (connection.contentType.isNullOrEmpty()) "text/plain"
                else connection.contentType.substringBefore(";").trim()

            return WebResourceResponse(
                mimeType,
                connection.contentEncoding,
                connection.responseCode,
                connection.responseMessage,
                request.requestHeaders,
                BufferedInputStream(connection.getInputStream())
            )

        } catch (e: IOException) {
            Log.e(TAG, e.message.toString())
        }

        // failed doing proxied http request: return empty response
        return WebResourceResponse(
            "text/plain", "UTF-8", 204, "No Content",
            emptyMap<String, String>(), ByteArrayInputStream(byteArrayOf())
        )
    }
}