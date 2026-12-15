# C&C Diagram DSL grammar

Grammar reference for the text DSL that defines the structure of a C&C (Component-and-Connector) view. The DSL is the single source of truth for that structure. Its premises:

- There are two notations: current (boxes, pills, ■ ports and ○ roles outside the boundary) and schematic (rectangles, chamfered polygons, pins and nets). Choosing a notation is the View layer's job; the DSL carries no notation information.
- Layout is the output of ELK `layered`, used as is. The DSL has no layout hints such as position, port side, or order.
- There is no type inheritance.
- A role's direction (`initiator` / `responder`) must always be stated.

## 1. Conceptual model

`component` and `connector` are kinds, like class/struct in a programming language. With these two kinds the user defines **component types** and **connector types**, and every box drawn in the diagram is an **instance** of such a type. An instance can also name only its kind, with no type.

A type decides four things:

- **Prop schema**: the custom property keys it may have, their value types (string, number, enum(int), enum(string)), and defaults.
- **Ports / roles**: predefined interfaces. Each may have a label, `desc`, and props. A connector type's roles also fix direction and multiplicity.
- **Styles**: fill color, stroke color, stroke width, line style.
- **Display information**: the type label (used for the stereotype and the connector header) and `caption`.

An instance receives everything its type defines, then sets prop values, and may add props and ports/roles the type does not have.

## 2. Example

```
// ── component types ──
component Spa "spa"
component Edge "edge"
component Service "service" {
  prop runtime: string = "Go"
  prop replicas: number = 1
}
component Worker "worker"
component Handler "handler"
component Domain "domain"
component Datastore "datastore" {
  styles { fill: "#E8F0FE"  stroke: "#1A73E8" }
  prop engine: enum("postgres", "mysql") = "postgres"
  port sql "SQL" {
    prop pool_size: number = 20
  }
}

// ── connector types ──
connector Https "HTTPS" {
  caption "req/reply"
  role client initiator
  role server responder
}
connector Grpc "gRPC" {
  caption "rpc"
  prop service: string
  role caller initiator
  role callee responder
}
connector Sql "SQL" {
  caption "data"
  role accessor initiator
  role store responder
}
connector EventBus "Event Bus" {
  caption "pub/sub · {broker}"
  styles { dash: dashed }
  prop broker: enum("Kafka", "NATS") = "Kafka"
  prop qos: enum(0, 1, 2) = 1
  role publisher initiator [1..*]
  role subscriber responder [*]
}
connector Oidc "OIDC" {
  caption "3-party"
  role client initiator
  role auth_server responder
  role resource_server responder
}
connector Call "call" { caption "in-proc"  role caller initiator    role callee responder }
connector Chan "chan" {
  caption "queue"
  styles { dash: dashed }
  role producer initiator
  role consumer responder
}

// ── instances ──
WebClient : Spa "Web Client" { port login  port api }
Gateway   : Edge "API Gateway" { port tokens  port public  port orders  port auth }
AuthSvc   : Service "Auth Service" { port oidc  port verify }

OrderSvc : Service "Order Service" {
  desc "Creates orders and drives their state transitions."
  prop replicas = 3
  prop slack = "#commerce"                 // ad-hoc prop not in the type
  port api  port pay  port db  port events

  OrderAPI    : Handler "Order API" { port api  port cmd }
  OrderCore   : Domain "Order Core" { port cmd  port db  port pay  port outbox }
  OutboxRelay : Worker "Outbox Relay" { port outbox  port events }

  OrderAPI.cmd     -[C8 : Call]-> OrderCore.cmd
  OrderCore.outbox -[C9 : Chan]-> OutboxRelay.outbox

  bind api    -> OrderAPI.api
  bind db     -> OrderCore.db
  bind pay    -> OrderCore.pay
  bind events -> OutboxRelay.events
}

OrderDB : Datastore "Order DB" {
  prop engine = "postgres"
  port sql { prop pool_size = 50 }         // override of a type port
}
PaymentSvc      : Service "Payment Service" { port charge  port events }
NotificationSvc : Worker "Notification Service" { port events }
InventorySvc    : Worker "Inventory Service" { port events }

WebClient.api  -[C1 : Https]-> Gateway.public
Gateway.orders -[C2 : Grpc]->  OrderSvc.api { prop service = "orders.v1" }
Gateway.auth   -[C3 : Grpc]->  AuthSvc.verify
OrderSvc.pay   -[C4 : Grpc]->  PaymentSvc.charge
OrderSvc.db    -[C5 : Sql]->   OrderDB.sql

C6 : EventBus
attach OrderSvc.events, PaymentSvc.events          -- C6.publisher
attach NotificationSvc.events, InventorySvc.events -- C6.subscriber

C7 : Oidc
attach WebClient.login -- C7.client
attach AuthSvc.oidc    -- C7.auth_server
attach Gateway.tokens  -- C7.resource_server

// untyped instance
Admin : component "Admin Console" { port api }
Admin.api -[audit "Audit" (writer, log)]-> AuthSvc.verify
```

## 3. Lexical rules

### Whitespace and statement separation

Whitespace is space, tab, `\r`, `\n`, and the BOM (`U+FEFF`). There is no statement separator (`;`), and newlines carry no meaning. Tokens are separated only by whitespace, so several declarations may share a line, as in `Handler : component { port req  port db }`.

### Comments

- `// ...`: to the end of the line.
- `/* ... */`: multi-line block comment. Does not nest. Unclosed: `E_UNTERMINATED_COMMENT`.

### Identifiers

Only ASCII identifiers of the form `[A-Za-z_][A-Za-z0-9_]*`. A display name with non-ASCII characters or spaces goes in the label string after the name (`Repo : Datastore "주문 DB"`).

### Reserved words

```
component  connector  port  role  attach  bind
styles     desc       prop  caption
```

Reserved words cannot be the name of a type, instance, port, or role, or a bare-identifier `prop` key (`E_RESERVED_NAME`). They may be used as string keys (`prop "caption" = "x"`).

The following are **contextual keywords**: keywords only in the listed positions, ordinary identifiers everywhere else.

| Contextual keyword | Where it is a keyword |
|---|---|
| `initiator`, `responder` | Right after a `role` name |
| `string`, `number`, `enum` | After the `:` in a `prop` declaration |

### Strings

| Form | Description |
|---|---|
| `"..."` | Single-line string. Must close before a newline. Supports the escapes `\"` `\\` `\'` `\/` `\n` `\t` `\r` `\b` `\f`; any other escape is `E_BAD_ESCAPE`. |
| `"""..."""` | Multi-line string. Allowed only in `desc`. Escapes are not processed. |

A triple-quoted string is normalized in this order:

1. Line breaks become `\n`.
2. One line break right after the opening `"""` is removed.
3. If the last line before the closing `"""` is only whitespace, that line is removed.
4. The common indentation (spaces/tabs) of the non-empty lines is removed, and whitespace-only lines become empty.

An unclosed string is `E_UNTERMINATED_STRING`. The string is then cut just before the next `}`, so a single missing quote does not swallow the enclosing block's closing brace.

### Numbers

- `NUMBER`: `-?[0-9]+(\.[0-9]+)?`. Exponents (`1e3`), a `+` sign, and forms like `.5` or `1.` are not supported.
- `INT`: a `NUMBER` with no sign and no decimal point. Used only in multiplicity.

There are no boolean literals.

### Symbols

| Symbol | Use |
|---|---|
| `{` `}` | Block |
| `.` | Anchor reference (`Owner.anchor`) |
| `:` | Instance type, `prop` value type, style property key and value |
| `=` | `prop` value |
| `--` | `attach` |
| `,` | Multiple ports in `attach`, `enum` members, role names in an inline connector |
| `->` | `bind` |
| `-[` `]->` | Inline connector |
| `(` `)` | `enum` members, role names in an inline connector |
| `[` `]` `..` `*` | Role multiplicity |

## 4. Grammar (EBNF)

```ebnf
file          = { topStmt } ;
topStmt       = typeDecl | stmt ;

(* types: top level only *)
typeDecl      = ( "component" | "connector" ) IDENT [ STRING ] [ "{" { typeBody } "}" ] ;
typeBody      = commonAttr | stylesBlock | propDecl | portDecl | roleDecl ;
stylesBlock   = "styles" "{" { IDENT ":" styleValue } "}" ;

(* instances *)
stmt          = instanceDecl | attachStmt | inlineConn ;
instanceDecl  = IDENT ":" typeRef [ STRING ] [ "{" { instanceBody } "}" ] ;
typeRef       = IDENT | "component" | "connector" ;
instanceBody  = commonAttr | propDecl | portDecl | roleDecl | bindStmt | stmt ;

commonAttr    = "desc" text | "caption" STRING ;

(* prop *)
propDecl      = "prop" key ( ":" propType [ "=" value ] | "=" value ) ;
propType      = "string" | "number" | "enum" "(" value { "," value } ")" ;

(* ports / roles *)
portDecl      = "port" IDENT [ STRING ] [ "{" { anchorBody } "}" ] ;
roleDecl      = "role" IDENT [ direction ] [ mult ] [ STRING ] [ "{" { anchorBody } "}" ] ;
direction     = "initiator" | "responder" ;
mult          = "[" ( INT [ ".." ( INT | "*" ) ] | "*" ) "]" ;
anchorBody    = "desc" text | propDecl ;

(* links *)
attachStmt    = "attach" anchorRef { "," anchorRef } "--" anchorRef ;
bindStmt      = "bind" IDENT "->" anchorRef ;
inlineConn    = anchorRef "-[" IDENT [ ":" IDENT ] [ STRING ] [ "(" IDENT "," IDENT ")" ] "]->" anchorRef
                [ "{" { commonAttr | propDecl } "}" ] ;

anchorRef     = IDENT "." IDENT ;
key           = IDENT | STRING ;
value         = STRING | NUMBER ;
styleValue    = value | IDENT ;
text          = STRING | TRIPLE_STRING ;
```

- Items inside a block may appear in any order.
- A label (`[ STRING ]`) must be a single-line string.
- The parser accepts one grammar; what is allowed where is checked in the model stage (sections 5 and 8). Two cases are errors in the parser itself:
  - A `roleDecl` without `direction` is `E_ROLE_DIR_MISSING`. It is optional in the grammar so that the omission gets its own code instead of a generic syntax error.
  - A type declaration starting with `component` / `connector` inside a component body is `E_NESTED_TYPE`.
- Components nest at most 64 levels. Deeper nesting raises `E_MAX_DEPTH`, and nothing below it is analyzed.

## 5. Constructs

### 5.1 Component types

```
component Datastore "datastore" {
  desc "Persistent store"
  caption "{engine}"
  styles { fill: "#E8F0FE"  stroke: "#1A73E8" }
  prop engine: enum("postgres", "mysql") = "postgres"
  port sql "SQL" { prop pool_size: number = 20 }
}
```

Declared at top level only. The body may hold `desc`, `caption`, `styles`, `prop` declarations, and `port`. A `role` is `E_ELEMENT_KIND`. The block may be omitted (`component Worker "worker"`). The label is shown as the stereotype; without one, the type name is used.

### 5.2 Connector types

```
connector EventBus "Event Bus" {
  caption "pub/sub · {broker}"
  styles { dash: dashed }
  prop broker: enum("Kafka", "NATS") = "Kafka"
  role publisher initiator [1..*]
  role subscriber responder [*]
}
```

Declared at top level only. The body may hold `desc`, `caption`, `styles`, `prop` declarations, and `role`. A `port` is `E_ELEMENT_KIND`. The label is shown in the connector header (`C6 · Event Bus`); without one, the type name is used.

Because the type decides an instance's kind, component types and connector types share one namespace. Types are collected before instances, so they may be declared anywhere in the file.

### 5.3 Instances

```
OrderDB : Datastore "Order DB" {
  prop engine = "postgres"
  port sql { prop pool_size = 50 }
}
Admin : component "Admin Console" { port api }
bus : connector { role pub initiator [*]  role sub responder [*] }
```

The form is `name : type [label] [block]`. Writing `component` or `connector` in the type position makes an untyped instance. The block may be omitted (`C6 : EventBus`). Without a label, the name is the display name.

An instance receives all of its type's prop schema and ports/roles. What its body may hold depends on its kind:

| Item | Component instance | Connector instance |
|---|---|---|
| `desc`, `caption` | O | O |
| `prop key = value` | O | O |
| Add / override `port` | O | X |
| Add / override `role` | X | O |
| `bind` | O | X |
| Child instances, `attach`, inline connectors | O | X |

A disallowed item is `E_ELEMENT_KIND`. Multiple `desc` entries are joined with newlines. Instances cannot have `styles`: styles come from the type, and the legend is built per type.

### 5.4 port / role

```
port api "Public API" {
  desc "REST endpoint exposed to the outside"
  prop version = "v2"
}
role publisher initiator [1..*] "Publisher" {
  prop topic: string = "order-events"
}
```

A port is a component's interface; a role is a connector's interface. Both may have a label, `desc`, and `prop`.

**Direction.** Every role has exactly one of `initiator` or `responder`; a missing one is `E_ROLE_DIR_MISSING`. `initiator` is the side that starts the interaction (caller, publisher, producer, client); `responder` is the side that receives it (callee, subscriber, consumer, server). Ports have no direction: which way a port flows is decided by the roles attached to it.

**Multiplicity.** How many ports may attach to a role. Default `[0..1]`.

| Notation | Meaning |
|---|---|
| `[n]` | Exactly n |
| `[n..m]` | At least n, at most m |
| `[n..*]` | At least n |
| `[*]` | `[0..*]` |

`n > m` or an upper bound of 0 is `E_MULT_INVALID`. When two or more ports attach to one role, the role is drawn once and the attachment lines meet at a junction before entering it (section 7).

**Override.** When an instance redeclares a port or role under a name its type already has, it modifies the inherited one instead of creating a new one. Label and `desc` are replaced; `prop` values are merged. A role override may omit direction and multiplicity (the type's values apply); if written, they must equal the type's (`E_ROLE_OVERRIDE`), because direction and multiplicity are the contract the type sets. There is no syntax to remove a port or role.

A role that an instance adds must state its direction, typed or not.

### 5.5 prop

```
prop runtime: string = "Go"         // value type + default
prop owner: string                  // no default = unset
prop replicas = 1                   // value type omitted: inferred from the literal (number)
prop tier: enum("gold", "silver")   // enum(string)
prop qos: enum(0, 1, 2) = 1         // enum(int)
```

**In a type (component type, connector type, and their ports/roles)**, `prop` is a schema declaration. `: valueType` declares that type; `= value` alone infers the value type from the literal and makes that value the default. Declaring the same key twice in one owner is `E_DUP_NAME`.

**In an instance (and its ports/roles, and inline connector blocks)**, only `prop key = value` is allowed. A key declared by the type gets its value set; an unknown key adds an ad-hoc prop. An ad-hoc prop's value type is inferred from the literal, so only string and number are possible. `prop key: valueType` in an instance is `E_PROP_DECL_IN_INSTANCE`. If the same key is set more than once, the last value wins.

**Value checks.**

- `string` takes only strings, `number` only numbers. Otherwise `E_PROP_TYPE`.
- An `enum` needs at least one member, all strings or all integers, with no duplicates. Otherwise `E_ENUM_INVALID`.
- An `enum` value and default must be one of the members. Otherwise `E_ENUM_VALUE`.

**Resolution order.** A prop's value is the instance's value, then the type's default, then unset. Unset props are not displayed.

A key is an identifier or a string. A bare identifier cannot be a value (`prop runtime = Go` is an error; write `"Go"`).

### 5.6 caption

```
caption "pub/sub · {broker}"
```

One line of secondary text attached to a box. It differs from `desc`, the long description shown in tooltips or the inspector. On a type it sets the default; on an instance (including an inline connector block) it overrides it. Written more than once, the last value wins.

`{key}` is replaced by the resolved prop value of the same element. With no value, `{key}` stays as is and a `W_CAPTION_PROP` warning is raised. Literal braces are written `{{` and `}}`.

`desc`, labels, and `caption` are always rendered as text, never interpreted as HTML.

### 5.7 styles

```
styles { fill: "#E8F0FE"  stroke: "#1A73E8"  strokeWidth: 1.5  dash: dashed }
```

Allowed only in types. Multiple blocks are merged; for the same property the later value wins.

| Property | Value | Applies to |
|---|---|---|
| `fill` | CSS color string | Box background |
| `stroke` | CSS color string | Box border; for connectors, also the attachment lines |
| `strokeWidth` | Number | Same as above |
| `dash` | `solid` (default), `dashed`, `dotted` | Same as above |

Shape is decided by the notation, so it is not a style property (current: rectangle and pill; schematic: rectangle and chamfered polygon). A connector type's `stroke`, `strokeWidth`, and `dash` apply to the connector's attachment lines as well as its border, which is why the net of an asynchronous connector is dashed in schematic. The color of port and role symbols is decided by the notation.

A property value is a string, a number, or a bare identifier (`dash: dashed`), which is stored as a string. `#` is not a token, so color codes must be quoted. Accepted colors: `#rgb`, `#rgba`, `#rrggbb`, `#rrggbbaa`, CSS named colors (including `transparent` and `currentcolor`), comma-form `rgb()`/`rgba()`, and `hsl()`/`hsla()`. An unknown property raises `W_UNKNOWN_STYLE_PROP` and an invalid value `W_INVALID_STYLE_VALUE`; both are then ignored.

### 5.8 attach

```
attach Owner.port -- conn.role
attach A.p, B.q -- bus.publisher
```

Links ports to a role. Left of `--` are component ports (several, comma-separated, allowed); right of it is a connector role. A statement with several ports equals one `attach` per port. Both owners must be **direct children** of the current scope: a top-level `attach` refers to top-level instances, and an `attach` in a component body refers to that component's direct children.

- One port may attach to several roles, including an initiator role and a responder role at once.
- When the ports on a role exceed its multiplicity upper bound, the `attach` that crossed it gets `E_MULT_MAX`.
- After all links are resolved, a role below its lower bound gets `W_MULT_MIN`.
- Repeating the exact same port-role pair raises `W_DUP_ATTACH`, and the two are merged.

### 5.9 bind

```
OrderSvc : Service {
  port api
  OrderAPI : Handler { port api }
  bind api -> OrderAPI.api
}
```

Delegates a composite component's port to a port of a child component. The left side is the name of a port of the component that holds the `bind`; the right side is a port of one of that component's direct child components. Links across hierarchy boundaries are expressed only with `bind`. One port may be delegated to several inner ports. Repeating the exact same binding raises `W_DUP_BIND`, and the two are merged.

### 5.10 Inline connectors

```
A.p -[name : Type "Label" (r1, r2)]-> B.q { caption "..."  prop k = v }
```

Shorthand that creates a two-role connector and links it in one line. The arrow in `-[ ... ]->` shows direction: **the left port attaches to the initiator role, the right port to the responder role.**

An **untyped inline** (`-[name]->`) is equivalent to:

```
name : connector "Label" {
  role r1 initiator
  role r2 responder
}
attach A.p -- name.r1
attach B.q -- name.r2
```

Omitted role names default to `a` and `b`.

A **typed inline** (`-[name : Type]->`) uses the type's roles. The type must have exactly two roles (otherwise `E_INLINE_ARITY`), one initiator and one responder. The initiator role attaches on the left, the responder role on the right. Role names may be given in parentheses; they must then exist in the type and be in (initiator, responder) order. Any mismatch is `E_INLINE_ROLES`. A connector whose two roles share a direction (peer style) cannot be written inline; use an instance declaration and `attach`.

- The connector is created in the current scope, and both ends must be direct child components of the current scope.
- A name that already exists in the same scope is `E_DUP_NAME`. To link to an existing connector, use `attach`.
- The trailing `{ ... }` block may hold only `desc`, `caption`, and `prop`.

## 6. Names, scope, and path IDs

- **Type namespace**: a single top-level one, shared by component and connector types; duplicates are `E_DUP_NAME`. Types can be referenced by name at any depth. Referencing an undefined type is `E_UNKNOWN_TYPE`.
- **Instance namespace**: component instances, connector instances, and inline connectors under the same parent share one namespace; duplicates are `E_DUP_NAME`. It is separate from the type namespace, so a type and an instance may share a name.
- Duplicate port/role names within one owner are `E_DUP_NAME`, and so is `(x, x)` in an inline connector. Declaring an inherited name is an override (5.4), not a duplicate.
- References are resolved after every element is registered, so declaration order does not matter. An `attach` higher in the file may refer to an element declared lower.
- A reference whose name exists in some other scope but is not a direct child of the current scope is `E_SCOPE`; one that exists nowhere is `E_UNRESOLVED_REF`. A role where a port is expected, or a port where a role is expected, is also `E_UNRESOLVED_REF`.

The View refers to structural elements by hierarchical path ID. Path IDs are built from instance names; types never appear in the View and have no ID. Renaming an instance changes its ID and orphans existing View entries, while changing an instance's type does not affect the ID.

| Target | Form | Example |
|---|---|---|
| Component / connector instance | Ancestor component names joined with `/` | `OrderSvc`, `OrderSvc/OrderCore`, `OrderSvc/C9` |
| Port / role | Owner path + `.` + name | `OrderSvc.api`, `OrderSvc/OrderCore.db`, `C6.publisher` |

## 7. Rendering and ELK translation

### Display rules

| Screen element | Source |
|---|---|
| Component title | Instance label; otherwise the name |
| Stereotype (current `«service»`, schematic `SERVICE`) | Type label; otherwise the type name. An untyped composite shows `composite`; other untyped instances show none |
| Connector header `C1 · HTTPS` | Instance label or name · type label. Untyped: the first part only |
| Schematic connector tag (`PUB/SUB · KAFKA`) | `caption`. The renderer uppercases it |
| `caption` in current | Tooltip |
| Port / role name | Label; otherwise the name |
| `×N` next to a role name | Number of attachments actually on that role (when N ≥ 2) |
| Junction dots | `junctionPoints` returned by ELK |
| Colors, lines | Type `styles` |

### ELK input

The options are fixed values, not set by the DSL.

| Option | Value |
|---|---|
| `elk.algorithm` | `layered` |
| `elk.direction` | `RIGHT` |
| `elk.edgeRouting` | `ORTHOGONAL` |
| `elk.hierarchyHandling` | `INCLUDE_CHILDREN` |
| `elk.portConstraints` | `FREE` |

The graph is built as follows:

- Component instances and connector instances are nodes. A composite is a node whose children are its child instances.
- Ports and roles are ELK ports of their owning node.
- An attachment is an edge whose direction comes from the role: **initiator role: port → role; responder role: role → port**. The graph therefore flows initiator component → connector → responder component.
- A `bind` is an edge between the composite's hierarchical port and the inner port. If the outer port's outside attachments are all responder roles, it runs outside → inside; if all initiator roles, inside → outside. If the outer port has no attachments or both directions are mixed, the same test is applied to the inner port's attachments; if that still decides nothing, outside → inside.

With `portConstraints` set to `FREE`, ELK picks each port's side from its edge directions: a port with only incoming edges sits on WEST, one with only outgoing edges on EAST. `FIXED_SIDE` and `FIXED_ORDER` are not used because they require `port.side` (and `port.index`) on every port.

## 8. Diagnostic codes

A diagnostic has the form `{ severity, code, message, from, to }`, and messages are in Korean. If there is any error, no model is built and the screen keeps the last successful result. With warnings only, the model is built normally.

| Code | Severity | Stage | Meaning |
|---|---|---|---|
| `E_UNKNOWN_CHAR` | error | lexer | Unknown character |
| `E_UNTERMINATED_STRING` | error | lexer | Unclosed string |
| `E_UNTERMINATED_COMMENT` | error | lexer | Unclosed block comment |
| `E_BAD_ESCAPE` | error | lexer | Unsupported escape |
| `E_SYNTAX` | error | parser | Syntax error |
| `E_RESERVED_NAME` | error | parser | Reserved word used as a name or key |
| `E_MAX_DEPTH` | error | parser | Nesting too deep |
| `E_NESTED_TYPE` | error | parser | Type declared outside top level |
| `E_ROLE_DIR_MISSING` | error | parser | Role direction missing |
| `E_DUP_NAME` | error | model | Duplicate name among types, instances, ports/roles, or prop declarations |
| `E_UNKNOWN_TYPE` | error | model | Reference to an undefined type |
| `E_ELEMENT_KIND` | error | model | Item not allowed for the kind. E.g. a role in a component type/instance; a port, bind, or child element in a connector type/instance; a component type used inline |
| `E_UNRESOLVED_REF` | error | model | Reference not found, or of the wrong kind |
| `E_SCOPE` | error | model | Reference to an element that is not a direct child of the current scope |
| `E_ROLE_OVERRIDE` | error | model | An overridden role's direction or multiplicity differs from the type's |
| `E_PROP_DECL_IN_INSTANCE` | error | model | `prop key: valueType` used on the instance side |
| `E_PROP_TYPE` | error | model | Value or default differs from the declared value type |
| `E_ENUM_INVALID` | error | model | Empty enum, mixed strings/integers, non-integer number, or duplicate member |
| `E_ENUM_VALUE` | error | model | Value or default that is not an enum member |
| `E_MULT_INVALID` | error | model | Lower bound greater than upper bound, or upper bound 0 |
| `E_MULT_MAX` | error | model | Ports on a role exceed the upper bound |
| `E_INLINE_ARITY` | error | model | The type of a typed inline does not have exactly two roles |
| `E_INLINE_ROLES` | error | model | The type's two roles are not one initiator and one responder, or the parenthesized role names are not in the type or are out of order |
| `W_MULT_MIN` | warning | model | Ports on a role below the lower bound |
| `W_CAPTION_PROP` | warning | model | No prop value for a `{key}` in `caption` |
| `W_UNKNOWN_STYLE_PROP` | warning | model | Unknown style property |
| `W_INVALID_STYLE_VALUE` | warning | model | Invalid style property value |
| `W_DUP_ATTACH` | warning | model | Duplicate port-role link |
| `W_DUP_BIND` | warning | model | Duplicate binding |

The parser skips a statement that fails and resumes at the next statement start or the block's `}`. So each statement reports at most one error and the remaining statements are still analyzed. Name resolution runs on the recovered parts even when there are syntax errors, so syntax errors and reference errors show up together.
