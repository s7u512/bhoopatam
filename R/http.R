# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0

# Going online. Every request to a map server passes through http_request().

# Map servers ask apps to say who they are, so their owners can get in touch
user_agent <- function() {
  version <- utils::packageVersion("bhoopatam")
  sprintf("bhoopatam/%s (https://github.com/s7u512/bhoopatam)", version)
}

# The address of the server that the user chose, as an option or in the environment, or NULL. It can
# hold the user's key, so messages only ever show the server's name (see host_of()).
chosen_server <- function(option, variable) {
  url <- getOption(option, Sys.getenv(variable))
  if (identical(url, "")) return(NULL)
  if (!rlang::is_string(url) || !grepl("^https?://[^/]+/", url)) {
    cli::cli_abort(
      c(
        "The map server's address is not a full web address.",
        "i" = "It should look like {.val https://example.org/path/}.",
        "i" = "It is set in {.code options({option} = )} or {.envvar {variable}}."
      ),
      class = "bhoopatam_error",
      call = NULL
    )
  }
  url
}

# One connection is used again and again, which spares the server work
connection <- new.env(parent = emptyenv())

# One request. Returns list(status, content), or stops if the server cannot be reached. A server that
# was found but refused to talk, or stayed silent, gets the status "refused" or "silent". The content
# is raw, and its attribute "sent" says how many bytes came over the network.
http_request <- function(url, timeout = 30) {
  if (is.null(connection$handle)) connection$handle <- curl::new_handle()
  handle <- curl::handle_reset(connection$handle)
  curl::handle_setopt(
    handle,
    useragent = user_agent(), timeout = timeout, connecttimeout = min(15, timeout),
    accept_encoding = "gzip", http_content_decoding = 0
  )
  res <- tryCatch(
    curl::curl_fetch_memory(url, handle),
    error = function(e) {
      status <- server_trouble(e)
      if (is.null(status)) abort_unreachable(url, conditionMessage(e))
      status
    }
  )
  if (is.character(res)) return(list(status = res, content = raw()))
  list(status = res$status_code, content = unpack(res$content))
}

unpack <- function(content) {
  packed <- length(content) > 2 && identical(content[1:2], as.raw(c(0x1f, 0x8b)))
  structure(if (packed) memDecompress(content, "gzip") else content, sent = length(content))
}

as_text <- function(content) {
  text <- rawToChar(as.vector(content))
  Encoding(text) <- "UTF-8"
  text
}

# Whether an error is the server's doing, and not that of the user's connection. curl says
# "Operation timed out" if it got through but heard nothing, and "Connection timed out" if it did not
# get through. A computer that is offline cannot even look up the server's address.
server_trouble <- function(error) {
  message <- conditionMessage(error)
  if (grepl("Operation timed out", message, fixed = TRUE)) return("silent")
  if (grepl("Failed to connect|Connection refused|Connection reset", message)) return("refused")
  NULL
}

abort_unreachable <- function(url, reason) {
  host <- host_of(url)
  cli::cli_abort(
    c(
      "Could not reach {.val {host}}.",
      "x" = "{reason}",
      "i" = "Check your internet connection, then run the same command again."
    ),
    class = c("bhoopatam_error_unreachable", "bhoopatam_error"),
    call = NULL
  )
}

# Seconds to wait before each new try when a server is busy
retry_waits <- function() getOption("bhoopatam.retry_waits", c(15, 30, 60))

# Asks again, with longer and longer waits, while the server is busy. A silent server is only asked
# twice, because each try takes long. So is one that refuses the connection, because it may
# have blocked the user, and asking more could make that last longer.
# `failed(content)` says why an answer that looks fine is not, or returns NULL.
request_politely <- function(url, what, failed = function(content) NULL) {
  if (recently_refused(url)) abort_refused(url, what, asked = FALSE)
  waits <- retry_waits()
  silences <- 0
  refusals <- 0
  for (try in seq_len(length(waits) + 1)) {
    res <- http_request(url)
    silences <- silences + (res$status == "silent")
    refusals <- refusals + (res$status == "refused")
    reason <- switch(as.character(res$status),
      "200" = failed(res$content),
      silent = "It did not answer in time",
      refused = "It refused the connection",
      paste("It answered with error", res$status)
    )
    if (is.null(reason)) return(res$content)
    busy <- res$status %in% c("silent", "refused", 200, 429, 502, 503, 504)
    if (!busy || silences == 2 || refusals == 2 || try > length(waits)) break
    trouble <- if (res$status == "refused") "refused the connection" else "is busy"
    cli::cli_inform("The map server {trouble}. Trying again in {waits[try]} second{?s}.")
    Sys.sleep(waits[try])
  }
  if (res$status == "refused") {
    note_refusal(url)
    abort_refused(url, what, asked = TRUE)
  }
  cli::cli_abort(
    c(
      "The map server did not return the {what}.",
      "x" = "{reason}.",
      "i" = if (busy) "It is a free, shared service. Please try again in a few minutes."
    ),
    class = c("bhoopatam_error_server", "bhoopatam_error"),
    call = NULL
  )
}

# Leaving a server alone after it refused ------------------------------------------------------

# When each server last refused, by its address. Only kept until R is closed.
refusals_seen <- new.env(parent = emptyenv())

refusal_rest <- 15 * 60 # seconds to leave a server alone

host_of <- function(url) sub("^https?://([^/]+).*", "\\1", url)

note_refusal <- function(url) assign(host_of(url), Sys.time(), envir = refusals_seen)

recently_refused <- function(url) {
  last <- refusals_seen[[host_of(url)]]
  !is.null(last) && difftime(Sys.time(), last, units = "secs") < refusal_rest
}

# `asked` is whether the server was asked just now, or left alone because it refused before
abort_refused <- function(url, what, asked) {
  host <- host_of(url)
  cli::cli_abort(
    c(
      "The map server did not return the {what}.",
      "x" = if (asked) {
        "{.val {host}} refused the connection."
      } else {
        "{.val {host}} refused the connection a short while ago, so it was not asked again."
      },
      "i" = "It may be overloaded, or it may have blocked you for a while after many downloads.",
      "i" = "Please wait a few hours before you try again. Maps you already have still work."
    ),
    class = c("bhoopatam_error_refused", "bhoopatam_error_server", "bhoopatam_error"),
    call = NULL
  )
}
