# Red Juniors

The records of a volunteer blood-donor group in Mawlamyine: its members, the blood they give to patients, the money the group receives and spends, and the screening results worth noting. The app and its backend share this language.

## Language

### People

**Member** (အဖွဲ့ဝင်, သွေးလှူရှင်):
A person registered with the group as a blood donor.
_Avoid_: donor (ambiguous with Money Donor), user

**Patient** (လူနာ):
A person who received blood from a Member.
_Avoid_: recipient

**Money Donor** (အလှူရှင်):
A person or organisation that gives money to the group.
_Avoid_: donor, donar

**Monthly Sponsor** (လစဉ်ထောက်ပံ့သူ):
A supporter who gives a regular monthly amount, kept apart from the Ledger.

### Giving blood

**Donation** (သွေးလှူမှု):
One unit of blood given by a Member to a Patient at a Hospital on a date.

**Unlinked Donation**:
A Donation that names its patient in writing but is not yet attached to a Patient.

**Hospital** (ဆေးရုံ/ဆေးခန်း):
A hospital or clinic where blood is given or tested, known by one full name.
_Avoid_: lab, lab name, short forms such as ငွေမိုး or ဆေးရုံကြီး

**Waiting Period**:
The four calendar months after a Member's last Donation during which they should not give again.

**Eligible Date**:
The day a Member's Waiting Period ends.

**Note** (မှတ်ချက်):
A caution staff write on a Member to read before calling them, such as a phone that is off, being away, or being unwell. A dash alone is not a Note.
_Avoid_: remark, comment

**Availability**:
The one group a Member falls in when staff look for someone to give blood: Turned Off, Has Note, Waiting or Can Donate, taking the first that applies.
_Avoid_: caution, to-check, and the colour names green, yellow, red

**Turned Off** (ပိတ်ထား):
A Member staff have marked as not to be asked.
_Avoid_: disabled, unavailable

**Has Note** (မှတ်ချက်ရှိ):
A Member who is not Turned Off and carries a Note, whether or not they are inside the Waiting Period.

**Waiting** (လ မပြည့်သေး):
A Member who is not Turned Off, has no Note, and is inside the Waiting Period.

**Can Donate** (လှူနိုင်):
A Member who is not Turned Off, has no Note, and is outside the Waiting Period or has never given.
_Avoid_: eligible, available

### Money

**Ledger** (ရ/သုံး ငွေစာရင်း):
The dated list of money the group received and money it spent.
_Avoid_: finance, donar list

**Income Record**:
One amount received on a date. It belongs to one Money Donor, and may word the name its own way for the occasion, unless it is Unlinked Income.
_Avoid_: donar record, donor record

**Unlinked Income**:
An Income Record that belongs to no Money Donor, such as a collection box or a gift from someone who does not want to be named.

**Expense Record** (အသုံးစရိတ်):
One amount the group spent on a date, with what it was for.

### Reports

**Monthly Summary** (လချုပ်) and **Yearly Summary** (နှစ်ချုပ်):
The totals and breakdowns for one calendar month or one calendar year.

**Income by Donor** (အလှူရှင်အလိုက် ရငွေ):
The Ledger's income for one month or one year laid out by Money Donor, with Unlinked Income as its own line. Its total is the Ledger's income for the same period.

**Special Event** (ထူးခြားဖြစ်စဉ်):
The number of abnormal blood-test findings recorded at one Hospital on one date.
