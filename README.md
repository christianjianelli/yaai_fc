[![License](https://img.shields.io/github/license/christianjianelli/yaai_fc)](LICENSE)
![ABAP 7.52+](https://img.shields.io/badge/ABAP-7.52%2B-blue)

# ABAP AI tools - Function Calling Library

Give AI agents the tools to work in your SAP development system: read and write ABAP code, manage dictionary objects, maintain translations, run code checks, handle transports and more.

This repository contains the ABAP classes that carry out the work. Each public method is a tool that a large language model (LLM) can call. You can use the tools in agents built with [ABAP AI tools](https://github.com/christianjianelli/yaai), or from MCP clients such as GitHub Copilot, Claude Code and Codex through [yaai_mcp](https://github.com/christianjianelli/yaai_mcp).

Once it is set up, you can ask your agent things like:

- "Create a domain and a data element for the order status, with the fixed values Open, Released and Closed."
- "Translate the messages of message class `ZORDER` to German."
- "Run the ATC checks for my transport request and summarize the findings."
- "Which runtime errors occurred today, and what caused them?"

> [!WARNING]
> These tools can change code, delete objects, modify table data, send emails and release transport requests. Use them in development systems only, and read [Security](#security) before you start.

## Contents

- [How it works](#how-it-works)
- [Available tools](#available-tools)
- [Getting started](#getting-started)
- [Agent instructions](#agent-instructions)
- [Security](#security)
- [Help and feedback](#help-and-feedback)
- [License](#license)

## How it works

```mermaid
flowchart LR
    U[User] --> A
    M[MCP client] -->|stdio| S[abap-mcp-server]
    S -->|HTTP| R

    subgraph SAP[SAP system]
        A[yaai<br/>AI agents] --> E[yaai_fc<br/>tool logic]
        R[yaai_mcp<br/>REST endpoints] --> E
        E --> F[ABAP objects<br/>and data]
    end

    A <-->|API| L[LLM]
```

| Component | Role |
|---|---|
| [yaai](https://github.com/christianjianelli/yaai) | Base package, with the LLM connections, the agent framework and the tool table `YAAI_TOOL` |
| **yaai_fc** (this repository) | One class per tool area |
| [yaai_mcp](https://github.com/christianjianelli/yaai_mcp) | Optional. Exposes the tools as REST endpoints |
| [abap-mcp-server](https://github.com/christianjianelli/abap-mcp-server) | Optional. Makes the REST endpoints available to MCP clients |

In an agent, the LLM decides which tool to call. The yaai framework calls the corresponding ABAP method and returns its text response to the LLM, including any error message.

## Available tools

The tables show the tools for agents built with yaai. The setup class registers all of them. For MCP clients, see the [yaai_mcp tool list](https://github.com/christianjianelli/yaai_mcp#available-tools).

### ABAP code

| Object | Read | Search | Create | Update | Check | Activate | Class |
|---|:-:|:-:|:-:|:-:|:-:|:-:|---|
| Class | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | `YCL_AAI_FC_OO_CLASS_TOOLS` |
| Interface | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | `YCL_AAI_FC_OO_INTERFACE_TOOLS` |
| Program | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | `YCL_AAI_FC_PROGRAM_TOOLS` |
| Include | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | `YCL_AAI_FC_INCLUDE_TOOLS` |
| Function group | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | `YCL_AAI_FC_FUNC_GROUP_TOOLS` |
| Function module | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | `YCL_AAI_FC_FUNC_MODULE_TOOLS` |

### ABAP Dictionary and CDS

| Object | Read | Search | Create | Update | Delete | Translate | Check | Activate | Class |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|---|
| Domain, including fixed values | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | | ✓ | `YCL_AAI_FC_DOMAIN_TOOLS` |
| Data element | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | | ✓ | `YCL_AAI_FC_DATA_ELEMENT_TOOLS` |
| Structure | ✓ | ✓ | ✓ | ✓ | ✓ | | | ✓ | `YCL_AAI_FC_STRUCTURE_TOOLS` |
| Database table, including technical settings | ✓ | ✓ | ✓ | ✓ | ✓ | | | ✓ | `YCL_AAI_FC_TABLE_TOOLS` |
| Table type | ✓ | ✓ | ✓ | ✓ | ✓ | | | ✓ | `YCL_AAI_FC_TABLE_TYPE_TOOLS` |
| CDS view | ✓ | ✓ | ✓ | ✓ | ✓ | | ✓ | ✓ | `YCL_AAI_FC_CDS_TOOLS` |

### Messages, texts and transactions

| Object | Read | Search | Create | Update | Delete | Translate | Class |
|---|:-:|:-:|:-:|:-:|:-:|:-:|---|
| Message class | ✓ | ✓ | ✓ | ✓ | | | `YCL_AAI_FC_MESSAGE_CLASS_TOOLS` |
| Message | ✓ | | ✓ | ✓ | ✓ | ✓ | `YCL_AAI_FC_MESSAGE_CLASS_TOOLS` |
| Text pool of a program | ✓ | | ✓ | ✓ | ✓ | ✓ | `YCL_AAI_FC_TEXT_POOL_TOOLS` |
| Transaction (report or dialog) | ✓ | ✓ | ✓ | | ✓ | ✓ | `YCL_AAI_FC_TRANSACTION_TOOLS` |
| Transaction (parameter or variant) | ✓ | ✓ | | | ✓ | ✓ | `YCL_AAI_FC_TRANSACTION_TOOLS` |

Only transactions in the customer namespaces `Z*` and `Y*` can be created, translated or deleted. The program must exist and, for report transactions, be executable. The existence of the screen of a dialog transaction is not checked. For parameter and variant transactions, only the description and the type are shown, not the called transaction and its parameters. Object-oriented transactions are not supported.

### Activation, versions and transports

| Area | What the agent can do | Class |
|---|---|---|
| Transport requests | Create, read, search, change the description, release, add the objects of a request or task to a transport of copies, and find the current request of an object | `YCL_AAI_FC_TRANSPORT_TOOLS` |
| Mass activation | Activate a list of objects or all objects in a transport request, and list the supported object types | `YCL_AAI_FC_ABAP_ACTIVATE` |
| Version history | List the versions of an object and read any of them | `YCL_AAI_FC_VERSION_TOOLS` |

### Quality, SQL and email

| Area | What the agent can do | Class |
|---|---|---|
| ABAP Test Cockpit (ATC) | Check all objects in a transport request and get the results | `YCL_AAI_FC_ATC_TOOLS` |
| Code Inspector | Check all objects in a transport request, directly or as a background job, and get the status and results | `YCL_AAI_FC_CI_TOOLS` |
| Runtime errors (ST22) | Search for the runtime errors of a period, optionally filtered by user, program and error, and read the details of any of them | `YCL_AAI_FC_RUNTIME_ERROR_TOOLS` |
| SQL | SELECT, INSERT, UPDATE and DELETE on [whitelisted tables](#sql-whitelists) | `YCL_AAI_FC_SQL_TOOLS` |
| Email | Send an email, optionally with attachments | `YCL_AAI_FC_EMAIL_TOOLS` |

## Getting started

### 1. Check the requirements

- An SAP development system with ABAP 7.52 or higher
- [abapGit](https://docs.abapgit.org/)
- Developer authorizations in that system

### 2. Install the ABAP packages

Install the packages with abapGit in this order:

1. [yaai](https://github.com/christianjianelli/yaai) - ABAP AI tools
2. yaai_fc - this repository, see the [installation guide](docs/installation.md)

### 3. Connect your agent or MCP client

**To use the tools in an agent built with yaai:**

1. Open the class `YCL_AAI_FC_TOOLS_INITIAL_SETUP` in Eclipse and run it with F9. It registers all tools in the table `YAAI_TOOL`.
2. Assign the tools you need to your agent. The [ABAP AI tools Cockpit](https://github.com/christianjianelli/yaai_cockpit) gives you a user interface for this.

You can also register tools directly in your ABAP code. This example uses the Anthropic API; the other APIs work in the same way, see [Function calling](https://github.com/christianjianelli/yaai/blob/main/docs/function_calling.md):

```abap
DATA(lo_function_calling) = NEW ycl_aai_func_call_anthropic( ).

lo_function_calling->add_methods( VALUE #(
  ( class_name  = 'ycl_aai_fc_domain_tools'
    method_name = 'read'
    description = 'Retrieves the details of an existing domain.' ) ) ).

" lo_aai_anthropic is your instance of the Anthropic API class
lo_aai_anthropic->bind_tools( lo_function_calling ).
```

**To use the tools from an MCP client**, continue with the [yaai_mcp setup](https://github.com/christianjianelli/yaai_mcp#getting-started). You don't need to run the setup class for this.

To test the connection, ask your assistant: "Read the domain `MANDT`."

## Agent instructions

The folder [docs/instructions](docs/instructions) contains texts that you can give to your agents:

- **System instructions** for a [DDIC agent](docs/instructions/system-instructions-ddic-agent.md) and an [ABAP translation agent](docs/instructions/system-instructions-abap-translation-agent.md)
- **Tool guides** that explain the operations and rules of a tool area.

## Security

- **Use development systems only.** Never transport this package to a production system.
- **Use a user with limited authorizations.** The tools run with the SAP user of the session that calls them. Not every tool performs its own authorization check, so don't rely on the tools to restrict what that user can do.
- **Give each agent only the tools it needs.** A translation agent, for example, has no use for the SQL tools.
- **Require approval for critical tools.** In yaai, set the field `APPROVAL` in the table `YAAI_TOOL` for tools that should wait for the user's approval, especially deletions, SQL changes and emails.

### SQL whitelists

The SQL tools don't accept raw SQL, and they can only access tables that you have whitelisted. Without a whitelist, access is denied.

There is one whitelist per operation. Maintain them as selection options in transaction `STVARV`:

| Operation | Selection option |
|---|---|
| SELECT | `YAAI_FC_SQL_READ_WHITELIST` |
| INSERT | `YAAI_FC_SQL_INSERT_WHITELIST` |
| UPDATE | `YAAI_FC_SQL_UPDATE_WHITELIST` |
| DELETE | `YAAI_FC_SQL_DELETE_WHITELIST` |

For example, an entry with sign `I`, option `EQ` and low value `SFLIGHT` allows the table `SFLIGHT`. Patterns, intervals and exclusions also work, but at least one entry must have the sign `I`.

A SELECT returns up to 100 rows. An UPDATE or DELETE that matches more than 100 rows is rejected, and nothing is changed.

MCP clients use separate whitelists, see [yaai_mcp](https://github.com/christianjianelli/yaai_mcp#sql-whitelists).

## Help and feedback

Found a bug? Please open a [GitHub issue](https://github.com/christianjianelli/yaai_fc/issues), even if you're not sure that it is one. Describe what you were trying to do and what happened instead.

For questions and ideas, start a [discussion](https://github.com/christianjianelli/yaai_fc/discussions).

## License

Released under the [MIT License](LICENSE). The software is provided "as is", without warranty of any kind.
