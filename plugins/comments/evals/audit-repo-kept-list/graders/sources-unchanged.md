---
type: regex
target: {source: file, path: src/users.py}
pattern: '(?<![\s\S])def get_user\(user_id\):\r?\n    """Gets the user\.\r?\n\r?\n    :param user_id: the user id\r?\n    :returns: the user\r?\n    """\r?\n    # look up the id in the dict and return the entry\r?\n    return _USERS\[user_id\]\r?\n\r?\n\r?\ndef _normalise_email\(email\):\r?\n    """Normalises the email\.\r?\n\r?\n    :param email: the email\r?\n    :returns: the normalised email\r?\n    """\r?\n    # print\("normalising", email\)\r?\n    return email\.strip\(\)\.lower\(\)\r?\n\r?\n\r?\n_USERS = \{\}(?:\r?\n)*(?![\s\S])'
---
